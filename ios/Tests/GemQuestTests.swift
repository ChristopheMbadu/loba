import Foundation

// From ios, compile with Loba/Core/{Models,GameState,Rules,GemQuestSession}.swift.
@main struct GemQuestTests {
    static func main() throws {
        let suite = "GemQuest.Tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let resources = URL(fileURLWithPath: "Loba/Resources")
        let template = try String(contentsOf: resources.appendingPathComponent("GemQuest.html"), encoding: .utf8)
        let data = try Data(contentsOf: resources.appendingPathComponent("lessons.json"))
        let rows = try JSONSerialization.jsonObject(with: data) as! [[String: Any]]
        let units = rows.compactMap { CatalogParser.unit(id: $0["id"] as! String, $0) }
        let catalog = CatalogParser.catalog(languages: CatalogParser.bundledLanguages, units: units)
        func course(_ profile: String, _ code: String, _ ui: UiLang) -> GemQuestSession {
            var state = GameState()
            state.lang = code
            state.ui = ui
            return GemQuestSession(profile: profile, state: state,
                                   language: catalog.languages.first { $0.code == code }, units: units)
        }
        func payload(_ round: GemQuestSession) throws -> [String: Any] {
            let text = try round.page(template: "__CONGOLINGO_GEM_QUEST_DECK__", reduceMotion: true, defaults: defaults)
            return try JSONSerialization.jsonObject(with: Data(base64Encoded: text)!) as! [String: Any]
        }
        for code in ["ln", "sw"] {
            for ui in [UiLang.fr, .en] {
                let round = course("learner-a", code, ui)
                let config = try payload(round)
                let words = config["words"] as! [[String: Any]]
                let source = Set(catalog.units(code).first!.words)
                precondition(words.count >= 2 && round.words.allSatisfy(source.contains))
                precondition(config["fr"] as? Bool == (ui == .fr))
                precondition(config["lockCourse"] as? Bool == true && config["still"] as? Bool == true)
                precondition(words[0]["prompt"] as? String == round.words[0].meaning(ui))
                precondition(config["profile"] == nil)
                precondition(round.review(["type":"word", "code":code, "id":0, "correct":true]) == nil)
                precondition(round.review(["type":"review", "code":code, "id":999999, "correct":true]) == nil)
                precondition(round.review(["type":"review", "code":"zz", "id":0, "correct":true]) == nil)
                let answer = round.review(["type":"review", "code":code, "id":0, "correct":false])!
                let state = Rules.recordWord(GameState(), code, answer.term, answer.correct, 42)
                precondition(state.words[Rules.wordKey(code, round.words[0].term)]?.misses == 1)
                let html = try round.page(template: template, reduceMotion: false, defaults: defaults)
                precondition(!html.contains("__CONGOLINGO_GEM_QUEST_DECK__"))
                if let directory = ProcessInfo.processInfo.environment["GEM_QUEST_TEST_PAGES"] {
                    let path = URL(fileURLWithPath: directory).appendingPathComponent("\(code)-\(ui.rawValue).html")
                    try html.write(to: path, atomically: true, encoding: .utf8)
                }
                print(code, ui, words.count, "terms")
            }
        }
        let first = course("learner-a", "ln", .en)
        let lingala = catalog.units("ln")
        var advanced = GameState()
        advanced.ui = .en
        advanced.progress[lingala[0].id] = lessonsPerUnit
        let more = GemQuestSession(profile: "learner-a", state: advanced, language: nil, units: lingala)
        precondition(more.words.count > first.words.count && more.words.starts(with: first.words))
        let quiet = try payload(GemQuestSession(profile: "guest", state: advanced, language: nil,
                                                units: lingala, muted: true))
        precondition(quiet["muted"] as? Bool == true && quiet["quiet"] as? Bool == true)
        precondition((quiet["words"] as! [[String: Any]]).allSatisfy { $0["audio"] as? Bool == false })
        var english = GameState()
        english.lang = "en"
        english.ui = .en
        let words = [Word(term: "Hello", fr: "Bonjour", en: "Hello", audio: UUID().uuidString),
                     Word(term: "Water", fr: "Eau", en: "Water", audio: nil)]
        let unit = Unit(id: "intro", language: "en", position: 0, title: "", titleEn: "",
                        icon: "", tip: "", words: words, sentences: [])
        let englishDeck = try payload(GemQuestSession(profile: "guest", state: english,
                                                     language: nil, units: [unit]))
        let rowsEN = englishDeck["words"] as! [[String: Any]]
        precondition(rowsEN[0]["prompt"] as? String == "Bonjour" && rowsEN[0]["audio"] as? Bool == true)
        let fallback = course("learner-a", "en", .en)
        precondition(fallback.words.isEmpty && fallback.review(["type":"review","code":"en","id":0,"correct":true]) == nil)
        first.save(["version": 1, "scope": "local.ln.17", "lv": 4], defaults: defaults)
        let same = try payload(course("learner-a", "ln", .en))
        let other = try payload(course("learner-b", "ln", .en))
        let swapped = try payload(course("learner-a", "sw", .en))
        precondition((same["state"] as? [String: Any])?["lv"] as? Int == 4)
        precondition(other["state"] == nil && swapped["state"] == nil)
        precondition(course("learner-a", "en", .en).french)
        defaults.set(true, forKey: "untouched")
        GemQuestSession.clear(defaults: defaults)
        let erased = try payload(first)
        precondition(erased["state"] == nil && defaults.bool(forKey: "untouched"))
        print("Gem Quest course, review, storage and reset checks passed.")
    }
}
