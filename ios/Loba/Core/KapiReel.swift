import Foundation
import ImageIO

/// One concatenated stream of standalone RGBA WebPs per clip. RIFF already
/// supplies a length, so indexing requires no decompression or sidecar.
enum KapiClip: String {
    case mbote = "kapi_mbote", elonga = "kapi_elonga"
    var frames: Int { self == .mbote ? 84 : 114 }
    var poster: Int { self == .mbote ? 24 : 36 }
    var duration: Double { Double(frames) / 30 }
    var totalFrames: Int { self == .mbote ? 2 * frames : frames }
}

actor KapiReel {
    private let stream: Data
    private let ranges: [Range<Int>]

    init?(_ clip: KapiClip, bundle: Bundle = .main) {
        guard let url = bundle.url(forResource: clip.rawValue, withExtension: "frames"),
              let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return nil }
        var offset = 0
        var index = [Range<Int>]()
        while offset < data.count {
            guard index.count < clip.frames, data.count - offset >= 12,
                  data[offset..<offset+4].elementsEqual("RIFF".utf8),
                  data[offset+8..<offset+12].elementsEqual("WEBP".utf8) else { return nil }
            let length = data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: offset + 4, as: UInt32.self)) }
            let stop = offset + 8 + Int(length)
            guard length >= 4, stop <= data.count else { return nil }
            index.append(offset..<stop)
            offset = stop
        }
        guard index.count == clip.frames else { return nil }
        ranges = index
        stream = data
    }

    func decode(_ i: Int) -> CGImage? {
        guard !Task.isCancelled, ranges.indices.contains(i) else { return nil }
        let bytes = stream.subdata(in: ranges[i])
        guard let src = CGImageSourceCreateWithData(bytes as CFData, nil) else { return nil }
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        return CGImageSourceCreateImageAtIndex(src, 0, options)
    }
}
