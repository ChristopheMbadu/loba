import Foundation

/// Freeze one course for a round. A catalog refresh must not change which term
/// an in-flight quiz answer belongs to. Only quiz answers affect Smart Review.
struct GemQuestSession: Identifiable {
    let id = UUID()
    let profile: String
    let code: String
    let language: String
    let french: Bool
    let quiet: Bool
    let muted: Bool
    let words: [Word]
    private static let prefix = "congolingo.gemquest.v1."
    private var key: String { Self.prefix + profile + "." + code }

    init(profile: String, state: GameState, language: Language?, units: [Unit], muted: Bool = false) {
        self.profile = profile
        code = state.lang
        let useFrench = state.ui == .fr || state.lang == "en"
        french = useFrench
        self.language = language?.name(useFrench ? .fr : .en).capitalized ?? state.lang.uppercased()
        self.muted = muted
        quiet = muted || !state.sound
        var answers = Set<String>(), meanings = Set<String>()
        let course = units.filter { $0.language == state.lang }
        let usable = Rules.unlockedWords(state, course).filter { word in
            let answer = word.term.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let meaning = word.meaning(useFrench ? .fr : .en).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !answer.isEmpty, !meaning.isEmpty, answer != meaning,
                  answer.count <= 32, meaning.count <= 40,
                  !answers.contains(answer), !meanings.contains(meaning) else { return false }
            answers.insert(answer)
            meanings.insert(meaning)
            return true
        }
        // The local starter vocabulary is used only for a missing or tiny course.
        words = usable.count < 2 && ["ln", "sw", "en"].contains(state.lang) ? [] : usable
    }

    func page(template: String, reduceMotion: Bool, defaults: UserDefaults = .standard) throws -> String {
        let marker = "__CONGOLINGO_GEM_QUEST_DECK__"
        guard template.contains(marker), !words.isEmpty || ["ln", "sw", "en"].contains(code)
        else { throw CocoaError(.fileReadCorruptFile) }
        let entries: [[String: Any]] = words.enumerated().map { i, word in
            ["id": i, "answer": word.term, "prompt": word.meaning(french ? .fr : .en),
             "audio": !muted && word.audio != nil]
        }
        var input: [String: Any] = [
            "code": code, "fr": french, "language": language, "words": entries,
            "quiet": quiet, "muted": muted, "still": reduceMotion, "externalSave": true,
            "canClose": true, "lockCourse": true
        ]
        if let data = defaults.data(forKey: key),
           let state = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            input["state"] = state
        }
        // Lesson text must never become executable HTML or JavaScript.
        let payload = try JSONSerialization.data(withJSONObject: input).base64EncodedString()
        return template.replacingOccurrences(of: marker, with: payload)
    }

    func save(_ state: [String: Any], defaults: UserDefaults = .standard) {
        guard state["version"] as? Int == 1, let scope = state["scope"] as? String,
              scope.hasPrefix("local.\(code)."), JSONSerialization.isValidJSONObject(state),
              let data = try? JSONSerialization.data(withJSONObject: state) else { return }
        defaults.set(data, forKey: key)
    }

    func review(_ event: [String: Any]) -> (term: String, correct: Bool)? {
        guard event["type"] as? String == "review", event["code"] as? String == code,
              let index = event["id"] as? Int, words.indices.contains(index),
              let correct = event["correct"] as? Bool else { return nil }
        return (words[index].term, correct)
    }

    static func clear(defaults: UserDefaults = .standard) {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            defaults.removeObject(forKey: key)
        }
    }
}
