import Foundation

struct Beats {
    enum Phrase: Int, CaseIterable {
        case hello, question, fine, dance
        var recording: String { ["kc_mbote", "kc_ozali_malamu", "kc_nazali_malamu", "kc_tokende_kobina"][rawValue] }
        var lingala: String { ["Mbote", "Ozali malamu?", "Nazali malamu", "Tokende kobina!"][rawValue] }
        func meaning(_ fr: Bool) -> String {
            (fr ? ["Bonjour", "Ça va ?", "Je vais bien", "Allons danser !"] :
                  ["Hello", "How are you?", "I’m fine", "Let’s go dancing!"])[rawValue]
        }
    }
    enum Phase { case cover, listen, answer, won, playMix, studio }
    static let beat = 60.0 / 112
    static let bar = 4 * beat
    static let stems = (0...4).map { "kapi_beat_\($0)" }
    private(set) var rounds: [[Phrase]] = [[.hello], [.question,.fine], [.hello,.dance], Phrase.allCases]
    private(set) var level = 0
    private(set) var step = 0
    private(set) var phase = Phase.cover
    private(set) var wrong: Phrase?
    private(set) var draft = [Phrase]()
    private(set) var mix = Phrase.allCases
    private(set) var last: Phrase?
    var hints = false
    var studio: Bool { phase == .playMix || phase == .studio }
    var playing: Bool { phase == .listen || phase == .playMix }
    var line: [Phrase] { studio ? mix : rounds[level] }
    var unlocked: Int { studio ? 4 : level + (phase == .won ? 1 : 0) }
    var showWords: Bool { studio || level < 2 || hints || wrong != nil || phase == .won }

    mutating func next() {
        guard phase == .cover || phase == .won else { return }
        if phase == .won {
            if level == 3 { phase = .playMix } else { level += 1 }
        }
        hints = false
        replay()
    }
    mutating func replay() {
        guard draft.isEmpty else { return }
        phase = studio ? .playMix : .listen
        step = 0; last = nil; wrong = nil
    }
    mutating func heard() {
        if playing { phase = studio ? .studio : .answer }
    }
    mutating func tap(_ p: Phrase) {
        if phase == .studio {
            draft.append(p)
            if draft.count == 4 {
                mix = draft
                draft.removeAll()
                replay()
            }
        } else if phase == .answer {
            guard line[step] == p else { wrong = p; return }
            wrong = nil; last = p; step += 1
            if step == line.count { phase = .won }
        }
    }
    mutating func undo() { if phase == .studio { _ = draft.popLast() } }
    mutating func restart() {
        self = Beats()
        rounds = [[.dance], [.hello,.question], [.fine,.dance], Bool.random() ? [.hello,.dance,.question,.fine] : [.question,.fine,.hello,.dance]]
        next()
    }
}
