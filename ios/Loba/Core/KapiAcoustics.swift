import Foundation
import Accelerate

/// Endpointing only. Metering never decides what the learner said.
struct KapiEndpoint {
    private var floor: Float = -58
    private var voiced = 0
    private var latest: TimeInterval = 0
    private(set) var hasVoice = false
    mutating func update(db: Float, seconds: TimeInterval) -> Bool {
        let threshold = min(-26, max(-47, floor + 10))
        if db > threshold {
            voiced += 1
            latest = seconds
            if voiced >= 3 { hasVoice = true }
        } else if !hasVoice {
            voiced = max(0, voiced - 1)
            floor = 0.7 * floor + 0.3 * max(-70, db)
        }
        return hasVoice && seconds - latest >= 0.78
    }
}

/// A limited, offline phrase spotter. Individual recordings are compared with
/// published course examples, never saved or presented as free transcription.
/// Includes competing out-of-dialogue phrases so a turn can be rejected.
enum KapiAcoustics {
    typealias Features = [[Float]]
    private static let bank: [String: Features] = {
        guard let url = Bundle.main.url(forResource: "kc_patterns", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let patterns = try? JSONDecoder().decode([String: Features].self, from: data) else { return [:] }
        return patterns
    }()
    static func recognize(_ pcm: Data, options: [String]) async -> String? {
        let samples = pcm.withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) }
        return match(features(samples), options: options, bank: bank)
    }

    // 25 ms Hann windows every 15 ms, pre-emphasis, 26 triangular mel filters
    // and 12 cepstral coefficients. A separate energy test rejects silence.
    static func features(_ samples: [Int16]) -> Features {
        guard samples.count >= 1920 else { return [] }
        let x = samples.map { Float($0)/32768 }
        var energy: [Float] = []
        for start in stride(from: 0, through: x.count-400, by: 240) {
            energy.append(x[start..<(start+400)].reduce(0) { $0 + $1*$1 } / 400)
        }
        guard let peak = energy.max(), peak > 0.000012,
              let first = energy.firstIndex(where: { $0 > peak*0.007 }),
              let last = energy.lastIndex(where: { $0 > peak*0.007 }),
              last-first >= 5, last-first <= 276,
              let plan = vDSP.FFT(log2n: 9, radix: .radix2, ofType: DSPSplitComplex.self) else { return [] }
        let window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: 400, isHalfWindow: false)
        let bins = (0..<28).map { Int(round(700 * (pow(1 + 7600.0/700, Double($0)/27) - 1) * 512/16000)) }
        let dct = (1...12).map { c in (0..<26).map { cos(Float.pi * Float(c) * (Float($0)+0.5) / 26) } }
        var result = Features()
        var frame = [Float](repeating: 0, count: 512)
        var real = [Float](repeating: 0, count: 256), imaginary = real, a = real, b = real, power = real
        for f in max(0,first-2)...min(energy.count-1,last+2) {
            let start = f*240
            for i in 0..<400 {
                frame[i] = (x[start+i] - 0.97*x[max(0,start+i-1)]) * window[i]
            }
            for i in 0..<256 { real[i] = frame[i*2]; imaginary[i] = frame[i*2+1] }
            real.withUnsafeMutableBufferPointer { re in
                imaginary.withUnsafeMutableBufferPointer { im in
                    a.withUnsafeMutableBufferPointer { ar in
                        b.withUnsafeMutableBufferPointer { bi in
                            let input = DSPSplitComplex(realp: re.baseAddress!, imagp: im.baseAddress!)
                            var output = DSPSplitComplex(realp: ar.baseAddress!, imagp: bi.baseAddress!)
                            plan.forward(input: input, output: &output)
                            vDSP_zvmags(&output, 1, &power, 1, 256)
                        }
                    }
                }
            }
            power[0] = 0
            var mel = [Float]()
            for j in 0..<26 {
                let left = bins[j], mid = bins[j+1], right = bins[j+2]
                var sum: Float = 0
                for k in left..<mid { sum += power[k] * Float(k-left) / Float(mid-left) }
                for k in mid..<right { sum += power[k] * Float(right-k) / Float(right-mid) }
                mel.append(log(max(peak*0.0005, sum)))
            }
            result.append(dct.map { vDSP.dot(mel, $0) })
        }
        // Partial mean subtraction reduces microphone colour without erasing
        // the vowel in a one-syllable answer.
        for c in 0..<12 {
            let average = result.reduce(Float.zero) { $0 + $1[c] } / Float(result.count)
            let scale = 1 / Float(1 + 4.0 / Double(c+1))
            for i in result.indices { result[i][c] = (result[i][c] - average * 0.76) * scale }
        }
        return result.map { row in
            let size = max(0.001,sqrt(vDSP.dot(row,row)))
            return row.map { ($0/size*1000).rounded()/1000 }
        }
    }

    // Band-limited dynamic time warping on normalized features.
    private static func cost(_ x: Features, _ y: Features) -> Float {
        let ratio = Float(x.count) / Float(max(1,y.count))
        guard ratio > 0.46, ratio < 2.12 else { return 2 }
        var last = [Float](repeating: 1000, count: y.count+1)
        last[0] = 0
        let radius = max(5, y.count/4)
        for i in x.indices {
            var next = [Float](repeating: 1000, count: y.count+1)
            let mid = i*y.count/x.count
            for j in max(0,mid-radius)...min(y.count-1,mid+radius) {
                let d = max(0,1-vDSP.dot(x[i],y[j]))
                next[j+1] = min(last[j] + 2*d, min(next[j],last[j+1]) + d + 0.048)
            }
            last = next
        }
        return last[y.count] / Float(x.count + y.count) + 0.10 * abs(log(ratio))
    }
    static func match(_ input: Features, options: [String], bank: [String:Features]) -> String? {
        guard !input.isEmpty else { return nil }
        var ranks: [String:Float] = [:]
        for (key, model) in bank {
            let name = key.replacingOccurrences(of: "_alt", with: "")
            ranks[name] = min(ranks[name] ?? 2, cost(input, model))
        }
        let candidates = ranks.filter { options.contains($0.key) }.sorted { $0.value < $1.value }
        guard let best = candidates.first, best.value < 0.49,
              best.value <= (ranks.values.min() ?? 2) + 0.018,
              candidates.count == 1 || candidates[1].value - best.value > 0.032 else { return nil }
        return best.key
    }
}
