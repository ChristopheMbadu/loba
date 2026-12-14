import Foundation

/// One daily set per learner and course. Persist only the identities and the answers,
/// then reconstruct the unfinished turn from today's catalog.
struct RadioMix {
    struct Draft: Codable {
        let day: String
        let terms: [String]
        var answers: [Int] = []
        var earned: Int? = nil
    }

    let words: [Word]
    let ui: UiLang
    let language: String
    private(set) var draft: Draft
    private(set) var targets = [0, 1, 2]
    var turn: Int { draft.answers.count }
    var finished: Bool { turn == targets.count }
    var reverse: Bool { turn >= 3 }
    var firstPass: Int { (0..<min(3,turn)).filter { draft.answers[$0] == $0 }.count }
    var rescued: Int { draft.answers.indices.filter { $0 >= 3 && draft.answers[$0] == targets[$0] }.count }
    var target: Int? { finished ? nil : targets[turn] }
    var order: [Int] {
        var options = [0, 1, 2]
        var seed = Self.hash(draft.day + ":" + String(turn) + ":" + draft.terms.joined())
        for i in [2, 1] {
            options.swapAt(i, seed % (i + 1))
            seed /= i + 1
        }
        return options
    }
    static func hash(_ text: String) -> Int {
        text.utf8.reduce(17) { ($0 * 131 + Int($1)) % 2147483647 }
    }
    static func normalized(_ text: String) -> String {
        text.lowercased().components(separatedBy: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters)).joined()
    }
    static let local = Set(["mbote","matondo","sangonini","ozalimalamu","nazalimalamu","kendemalamu","tikalamalamu","lobamalembe","nayokite"])
    func clip(_ word: Word) -> String? {
        let id = Self.normalized(word.term)
        guard language == "ln", Self.local.contains(id) else { return nil }
        let names = ["sangonini":"sango_nini", "ozalimalamu":"ozali_malamu", "nazalimalamu":"nazali_malamu",
                     "kendemalamu":"kende_malamu", "tikalamalamu":"tikala_malamu", "lobamalembe":"loba_malembe", "nayokite":"nayoki_te"]
        return "kc_" + (names[id] ?? id)
    }

    static func make(_ s: GameState, pool: [Word], day: String, now: Double, saved: Draft? = nil) -> RadioMix? {
        let ui = s.ui
        func distinct(_ input: [Word]) -> [Word] {
            var terms = Set<String>(), captions = Set<String>(), result = [Word]()
            for w in input {
                let a = normalized(w.term), b = normalized(w.meaning(ui))
                guard !a.isEmpty, !b.isEmpty, !terms.contains(a), !captions.contains(b) else { continue }
                terms.insert(a); captions.insert(b); result.append(w)
                if result.count == 3 { break }
            }
            return result
        }
        if let d = saved, d.day == day, d.terms.count == 3, d.answers.count <= 6 {
            let trio = distinct(d.terms.compactMap { t in pool.first { $0.term == t } })
            if trio.count == 3 {
                var round = RadioMix(words: trio, ui: ui, language: s.lang, draft: Draft(day: day, terms: d.terms))
                if d.answers.allSatisfy({ round.answer($0) }), round.finished == (d.earned != nil) {
                    round.draft.earned = d.earned
                    return round
                }
            }
        }
        // Interleave overdue recall with one fresh word. Prefer a real recording within each tier.
        let due = Rules.reviewWords(s, s.lang, pool, now)
        let ranked = pool.sorted { a, b in
            func rank(_ w: Word) -> (Int, Int, Int) {
                let played = s.words[Rules.wordKey(s.lang, w.term)] != nil
                let hasClip = w.audio != nil || (s.lang == "ln" && local.contains(normalized(w.term)))
                return (played ? 1 : 0, hasClip ? 0 : 1, hash(day + ":" + w.term + ":" + day + w.term))
            }
            return rank(a) < rank(b)
        }
        let trio = distinct(Array(due.prefix(2)) + ranked.filter { s.words[Rules.wordKey(s.lang,$0.term)] == nil } + due + ranked)
        guard trio.count == 3 else { return nil }
        return RadioMix(words: trio, ui: ui, language: s.lang, draft: Draft(day: day, terms: trio.map(\.term)))
    }
    @discardableResult mutating func answer(_ choice: Int) -> Bool {
        guard let target, words.indices.contains(choice) else { return false }
        if !reverse && target != choice { targets.append(target) }
        draft.answers.append(choice)
        return true
    }

    /// Apply the complete set once. Don't promote a known item just for testing it early.
    mutating func settle(_ state: GameState, now: Double, today: String) -> GameState {
        guard finished, draft.earned == nil, state.lang == language, draft.day == today else { return state }
        var next = state, combo = 0, best = 0, misses = 0
        for i in draft.answers.indices {
            let term = words[targets[i]].term, ok = draft.answers[i] == targets[i]
            if ok { combo += 1; best = max(combo, best) } else { combo = 0; misses += 1 }
            if i >= 3 && !ok { continue } // one penalty per word
            if ok, let previous = next.words[Rules.wordKey(language,term)], previous.due > now { continue }
            next = Rules.recordWord(next, language, term, ok, now)
        }
        let result = Rules.SessionResult(kind: .practice, mistakes: misses, bestCombo: best)
        let (updated,reward) = Rules.completeSession(next, result, now, today)
        draft.earned = reward.xp
        return updated
    }
}
