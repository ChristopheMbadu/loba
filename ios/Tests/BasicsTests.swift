import Foundation

// Run with: swiftc -parse-as-library Loba/Core/Models.swift Loba/Core/Basics.swift Tests/BasicsTests.swift Tests/BasicsStubs.swift -o /tmp/basics-tests && /tmp/basics-tests Loba/Resources/basics.json

@main
enum BasicsTests {
    static var failed = 0

    static func check(_ ok: Bool, _ what: String) {
        if !ok { failed += 1; print("FAIL: \(what)") }
    }

    static func main() throws {
        let data = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
        guard let ln = Basics.decode(data, lang: "ln") else { print("FAIL: no Lingala"); exit(1) }
        var studio = ln
        let sample = Word(term: "corrected number", fr: "35", en: "35", audio: "number-recording")
        let blue = Word(term: "corrected blue", fr: "bleu", en: "blue", audio: "colour-recording")
        studio.applyStudio([sample, blue, Word(term: "duplicate", fr: "35", en: "", audio: nil)])
        check(studio.numbers.entries[35] == sample, "the recorded number survives an unvoiced duplicate")
        check(Basics.parts(35, studio.numbers) == ["corrected", "number"], "grade the Studio wording")
        check(studio.colors.first { $0.id == "blue" }?.recording == blue, "colour recording follows its meaning")
        check(Basics.word(34, studio.numbers) == Basics.word(34, ln.numbers), "missing numbers retain bundled text")
        let n = ln.numbers
        for (number, word) in [(1, "moko"), (7, "nsambo"), (10, "zomi"), (11, "zomi na moko"), (19, "zomi na libwa"), (20, "ntuku mibale"),
                               (35, "ntuku misato na mitano"), (90, "ntuku libwa"), (99, "ntuku libwa na libwa"), (100, "nkama")] {
            check(Basics.word(number, n) == word, "\(number) should be \(word), is \(Basics.word(number, n))")
        }
        check(Basics.parts(48, n) == ["ntuku", "minei", "na", "mwambe"], "parts of 48")
        check(ln.colors.count == 6 && Set(ln.colors.map(\.id)).count == 6, "six colours")
        check(Basics.decode(data, lang: "xx") == nil, "an unknown language has no data")

        check(Basics.stars(mistakes: 0, of: 8) == 3 && Basics.stars(mistakes: 2, of: 8) == 2 && Basics.stars(mistakes: 4, of: 8) == 1 && Basics.stars(mistakes: 5, of: 8) == 0, "stars")
        check(Basics.open(Basics.levels[0], stars: [:]) && !Basics.open(Basics.levels[1], stars: [:]) && Basics.open(Basics.levels[1], stars: ["n1": 1]), "levels open in order")
        check(Basics.open(Basics.levels.last!, stars: [:]), "colours are open from the start")

        var rng = SystemRandomNumberGenerator()
        for level in Basics.levels {
            for _ in 0..<50 {
                let round = Basics.round(level, ln, using: &rng)
                check(round.count == 8, "\(level.id): eight questions")
                for ask in round {
                    switch ask {
                    case .count(let value, let options), .read(let value, let options):
                        check(options.contains(value) && Set(options).count == options.count && options.count == min(4, level.numbers.count), "\(level.id): choices for \(value)")
                        check(level.numbers.contains(value), "\(level.id): \(value) belongs")
                        if case .count = ask { check(value <= 10, "only small numbers are counted") }
                    case .build(let value, let tray):
                        var left = tray
                        for part in Basics.parts(value, n) {
                            if let at = left.firstIndex(of: part) { left.remove(at: at) } else { check(false, "\(level.id): tray for \(value) lacks \(part)") }
                        }
                        check(left.count == 2, "\(level.id): two words that do not belong")
                    case .paint(let c, let options), .name(let c, let options):
                        check(options.contains(c) && Set(options).count == 4, "\(level.id): colour choices")
                    }
                }
            }
        }
        print(failed == 0 ? "All basics tests passed" : "\(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
