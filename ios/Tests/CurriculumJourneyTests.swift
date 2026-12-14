// From ios: swiftc -parse-as-library Loba/Core/{Models,GameState,Rules,Exercises}.swift Tests/CurriculumJourneyTests.swift -o /tmp/journey && /tmp/journey
import Foundation

@main struct CurriculumJourneyTests {
    static func main() throws {
        let path = CommandLine.arguments.dropFirst().first ?? "Loba/Resources/lessons.json"
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let root = try JSONSerialization.jsonObject(with: data)
        let catalog: Catalog
        let expected: Int
        if let raw = root as? [[String: Any]] {
            expected = raw.count
            catalog = CatalogParser.catalog(languages: CatalogParser.bundledLanguages,
                units: raw.map { CatalogParser.unit(id: $0["id"] as! String, $0)! })
        } else {
            expected = ((root as! [String: Any])["lessons"] as! [Any]).count
            catalog = CatalogParser.published(data)!
        }
        var count = 0
        for language in catalog.languages.map({ $0.code }) {
            let units = catalog.units(language)
            precondition(!units.isEmpty)
            for ui in [UiLang.fr, .en] {
                for audio in [true, false] {
                    var state = GameState()
                    state.ui = ui
                    state.lang = language
                    for (position, unit) in units.enumerated() {
                        precondition(Rules.unitUnlocked(state, units, position))
                        for index in 0..<lessonsPerUnit {
                            if position + 1 < units.count {
                                precondition(!Rules.unitUnlocked(state, units, position + 1))
                            }
                            let queue = LessonBuilder.lesson(unit, index, pool: Rules.unlockedWords(state, units), canListen: audio, seen: [])
                            precondition(!queue.isEmpty)
                            var session = LessonSession(queue)
                            session.grade(.wrong)
                            session.next()
                            for _ in 0..<queue.count {
                                session.grade(.correct)
                                session.next()
                            }
                            precondition(session.finished && session.mistakes == 1 && session.progress == 1)
                            let result = Rules.SessionResult(kind: .lesson, unitId: unit.id, lessonIndex: index, mistakes: session.mistakes, bestCombo: session.bestCombo)
                            let (after, reward) = Rules.completeSession(state, result, 1000, "2026-12-14")
                            precondition(after.xp == state.xp + reward.xp && reward.xp == 10)
                            let bytes = try JSONSerialization.data(withJSONObject: after.json)
                            state = GameState(json: try JSONSerialization.jsonObject(with: bytes))!
                            precondition(state.progress[unit.id] == index + 1 && state.xp == after.xp && state.lang == language && state.ui == ui)
                            count += 1
                        }
                        precondition(Rules.unitDone(state, unit))
                    }
                }
            }
        }
        precondition(count == expected * lessonsPerUnit * 4)
        print(count, "lesson journeys passed")
    }
}
