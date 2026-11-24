import Foundation

/// Numbers and colours: the words come from `basics.json`, kept apart from the screens so a teacher can
/// correct them. Android reads the same file in `Basics.kt`.
struct BasicsData: Decodable {
    struct Numbers: Decodable {
        /// The words for 1 to 9, at their own index (index 0 is empty).
        let units: [String]
        let ten: String
        /// The word that goes before a unit to make tens: "ntuku mibale" is 20.
        let tens: String
        let and: String
        let hundred: String
        var entries: [Int: Word] = [:]
        private enum CodingKeys: String, CodingKey { case units, ten, tens, and, hundred }
    }

    struct Paint: Decodable, Equatable {
        let id: String
        var term: String
        let hex: String
        let fr: String
        let en: String
        var recording: Word? = nil
    }

    var numbers: Numbers
    var colors: [Paint]

    mutating func applyStudio(_ words: [Word]) {
        let byTerm = Dictionary(uniqueKeysWithValues: (1...100).map { (Basics.word($0, numbers).lowercased(), $0) })
        for word in words {
            if let n = Int(word.fr) ?? Int(word.en) ?? byTerm[word.term.lowercased()], (1...100).contains(n) {
                if numbers.entries[n]?.audio == nil || word.audio != nil { numbers.entries[n] = word }
            } else if let i = colors.firstIndex(where: {
                $0.en.lowercased() == word.en.lowercased() || $0.fr.lowercased() == word.fr.lowercased()
            }), colors[i].recording?.audio == nil || word.audio != nil {
                colors[i].term = word.term
                colors[i].recording = word
            }
        }
    }
}

enum Basics {
    private struct File: Decodable { let languages: [String: BasicsData] }

    static func decode(_ data: Data, lang: String) -> BasicsData? {
        (try? JSONDecoder().decode(File.self, from: data))?.languages[lang]
    }

    static func bundled(_ lang: String) -> BasicsData? {
        guard let url = Bundle.main.url(forResource: "basics", withExtension: "json"), let data = try? Data(contentsOf: url) else { return nil }
        return decode(data, lang: lang)
    }

    /// The words that make a number from 1 to 100, in order: 35 is ["ntuku", "misato", "na", "mitano"].
    static func parts(_ n: Int, _ d: BasicsData.Numbers) -> [String] {
        if let word = d.entries[n] { return word.term.split(whereSeparator: \.isWhitespace).map(String.init) }
        if n >= 100 { return [d.hundred] }
        let tens = n / 10, unit = n % 10
        var out: [String] = tens == 1 ? [d.ten] : tens > 1 ? [d.tens, d.units[tens]] : []
        if unit > 0 {
            if !out.isEmpty { out.append(d.and) }
            out.append(d.units[unit])
        }
        return out
    }

    static func word(_ n: Int, _ d: BasicsData.Numbers) -> String { parts(n, d).joined(separator: " ") }

    // MARK: levels

    struct Level: Identifiable, Equatable {
        let id: String
        /// The numbers practised; none for the colours.
        let numbers: [Int]
        var colours: Bool { numbers.isEmpty }
    }

    static let levels = [
        Level(id: "n1", numbers: Array(1...5)),
        Level(id: "n2", numbers: Array(6...10)),
        Level(id: "n3", numbers: Array(11...19)),
        Level(id: "n4", numbers: Array(stride(from: 20, through: 90, by: 10))),
        Level(id: "n5", numbers: (21...100).filter { $0 % 10 != 0 || $0 == 100 }),
        Level(id: "c1", numbers: [])
    ]

    /// A level opens once the one before it has a star. The colours are open from the start.
    static func open(_ level: Level, stars: [String: Int]) -> Bool {
        guard !level.colours, let at = levels.firstIndex(of: level), at > 0 else { return true }
        return (stars[levels[at - 1].id] ?? 0) > 0
    }

    static func stars(mistakes: Int, of total: Int) -> Int { mistakes == 0 ? 3 : mistakes <= 2 ? 2 : mistakes * 2 <= total ? 1 : 0 }

    // MARK: questions

    enum Ask: Equatable {
        /// This many shapes: which word?
        case count(Int, [Int])
        /// This word: which figure?
        case read(Int, [Int])
        /// This figure: put its words in order, from a tray with a few that do not belong.
        case build(Int, [String])
        /// This colour word: which paint? (Places in `colors`.)
        case paint(Int, [Int])
        /// This paint: which word?
        case name(Int, [Int])
    }

    private static func choices<G: RandomNumberGenerator>(_ answer: Int, from pool: [Int], using rng: inout G) -> [Int] {
        (Array(pool.filter { $0 != answer }.shuffled(using: &rng).prefix(3)) + [answer]).shuffled(using: &rng)
    }

    static func round<G: RandomNumberGenerator>(_ level: Level, _ data: BasicsData, count: Int = 8, using rng: inout G) -> [Ask] {
        if level.colours {
            let all = Array(data.colors.indices)
            var order: [Int] = []
            while order.count < count { order += all.shuffled(using: &rng) }
            return order.prefix(count).enumerated().map { i, c in
                let options = choices(c, from: all, using: &rng)
                return i.isMultiple(of: 2) ? .paint(c, options) : .name(c, options)
            }
        }
        var order: [Int] = []
        while order.count < count { order += level.numbers.shuffled(using: &rng) }
        let small = (level.numbers.max() ?? 0) <= 10
        return order.prefix(count).enumerated().map { i, n in
            if small { return i.isMultiple(of: 2) ? .count(n, choices(n, from: level.numbers, using: &rng)) : .read(n, choices(n, from: level.numbers, using: &rng)) }
            // Past ten, numbers are built from parts: mostly that, with a reading question now and then.
            if i % 3 == 2 { return .read(n, choices(n, from: level.numbers, using: &rng)) }
            let right = parts(n, data.numbers)
            let extra = data.numbers.units.filter { !$0.isEmpty && !right.contains($0) }.shuffled(using: &rng).prefix(2)
            return .build(n, (right + extra).shuffled(using: &rng))
        }
    }

    // MARK: stars, kept on this phone for each learner and language

    static func key(_ store: AppStore) -> String { "basics.\(store.learner?.email.lowercased() ?? "guest").\(store.state.lang)" }

    static func readStars(_ key: String) -> [String: Int] { UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:] }

    static func keep(_ stars: Int, for level: Level, _ key: String) {
        var all = readStars(key)
        all[level.id] = max(all[level.id] ?? 0, stars)
        UserDefaults.standard.set(all, forKey: key)
    }
}
