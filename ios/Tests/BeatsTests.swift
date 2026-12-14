import Foundation
import AVFoundation

@main struct BeatsTests {
    static func main() throws {
        var b = Beats()
        for round in 0...3 {
            b.next()
            precondition(b.phase == .listen && b.unlocked == round)
            b.tap(.hello)
            precondition(b.step == 0)
            b.heard()
            let answer = b.line
            let miss = Beats.Phrase.allCases.first(where: { $0 != answer[0] })!
            b.tap(miss)
            precondition(b.wrong == miss && b.step == 0 && b.showWords)
            b.tap(answer[0]); b.replay(); b.heard()
            precondition(b.step == 0 && b.wrong == nil)
            for value in answer { b.tap(value) }
            precondition(b.phase == .won && b.unlocked == round+1)
        }
        b.next(); b.heard(); b.tap(.dance); b.undo()
        precondition(b.draft.isEmpty && b.phase == .studio)
        for value in [Beats.Phrase.dance,.dance,.hello,.fine] { b.tap(value) }
        precondition(b.mix == [.dance,.dance,.hello,.fine] && b.phase == .playMix)
        b.heard()
        if let path = CommandLine.arguments.dropFirst().first, let bundle = Bundle(path:path) {
            for name in Beats.stems {
                let audio = try AVAudioFile(forReading:BeatAudio.url(name,bundle:bundle))
                precondition(abs(Double(audio.length)/audio.processingFormat.sampleRate-4*Beats.bar)<0.0001)
            }
            var previous: Data?
            for seq in [b.mix, Beats.Phrase.allCases] {
                let file = try BeatExport.write(seq, offset: Beats.beat * 3,bundle:bundle)
                defer { try? FileManager.default.removeItem(at:file) }
                let audio = try AVAudioFile(forReading:file)
                let data = try Data(contentsOf:file)
                precondition(audio.fileFormat.channelCount == 2 && audio.length == 378000)
                precondition(data != previous && data.count > 1_500_000)
                previous = data
            }
            print("Bundled recordings, loop durations and two four-bar WAV exports passed.")
        }
        b.restart()
        precondition(b.unlocked == 0 && b.phase == .listen)
        print("Four rounds, incorrect answers, replay, unlocks, remix, undo and restart passed.")
    }
}
