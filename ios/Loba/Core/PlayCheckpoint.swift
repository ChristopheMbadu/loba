import Foundation

/// Device-local drafts, separate from the completed progress synced to the server.
/// Scope by account, learning language and activity; never restore another learner's draft.
enum PlayCheckpoint {
    private static let prefix = "loba-play-v1:"
    static func key(owner: String?, language: String, activity: String) -> String {
        let parts = [owner?.lowercased() ?? "guest", language, activity]
        return prefix + (try! JSONEncoder().encode(parts)).base64EncodedString()
    }
    static func save<T: Encodable>(_ value: T, key: String, defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }
    static func load<T: Decodable>(_ type: T.Type, key: String, defaults: UserDefaults = .standard) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    static func remove(_ key: String, defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }
    static func clear(defaults: UserDefaults = .standard) {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) { remove(key, defaults: defaults) }
    }
}

enum LessonAnswer: Equatable, Codable {
    case choice(Word), tiles([String]), text(String), matched
}

struct LessonDraft: Equatable, Codable {
    var answer: LessonAnswer?
    var matched: Set<Int> = []
    var meaningOrder: [Int] = []
}

struct LessonCheckpoint: Codable {
    var session: LessonSession
    var draft: LessonDraft

    var valid: Bool {
        let s = session
        guard !s.queue.isEmpty, s.queue.count <= 500, s.index >= 0, s.index < s.queue.count,
              s.total > 0, s.total <= s.queue.count, s.solved >= 0, s.solved <= s.total,
              s.mistakes >= 0, s.combo >= 0, s.bestCombo >= s.combo,
              Set(s.queue.map(\.id)).count == s.queue.count else { return false }
        if case .match(let pairs) = s.current?.kind {
            let indices = Set(pairs.indices)
            return !pairs.isEmpty && draft.matched.isSubset(of: indices)
                && (draft.meaningOrder.isEmpty || (draft.meaningOrder.count == pairs.count && Set(draft.meaningOrder) == indices))
        }
        return true
    }
}

/// Save the actual board, not a new random seed, so its letters never move on resume.
struct PuzzleCheckpoint: Codable {
    struct Entry: Codable {
        let word: Word
        let cells: [[Int]]
        let example: [String]?
    }
    let unitID: String
    let grid: [String]
    let entries: [Entry]
    let found: [String]
    let hinted: Set<String>

    init(puzzle: Puzzle, found: [String], hinted: Set<String>) {
        unitID = puzzle.unit.id
        grid = puzzle.grid.map { String($0) }
        entries = puzzle.entries.map { Entry(word: $0.word, cells: $0.cells.map { [$0.row, $0.col] },
                                             example: $0.example.map { [$0.text, $0.fr, $0.en] }) }
        self.found = found; self.hinted = hinted
    }

    func restore(unit: Unit) -> Puzzle? {
        let board = grid.map(Array.init), ids = Set(entries.map { $0.word.term })
        guard unitID == unit.id, board.count == Puzzle.size, board.allSatisfy({ $0.count == Puzzle.size }),
              (3...Puzzle.count).contains(entries.count), ids.count == entries.count,
              Set(found).count == found.count, Set(found).isSubset(of: ids), hinted.isSubset(of: ids),
              found.count < entries.count else { return nil }
        var restored: [Puzzle.Entry] = []
        for entry in entries {
            guard let letters = Puzzle.letters(entry.word.term), entry.cells.count == letters.count,
                  entry.cells.allSatisfy({ $0.count == 2 && (0..<Puzzle.size).contains($0[0]) && (0..<Puzzle.size).contains($0[1]) }),
                  entry.example == nil || entry.example?.count == 3 else { return nil }
            let cells = entry.cells.map { Puzzle.Cell(row: $0[0], col: $0[1]) }
            guard cells.map({ board[$0.row][$0.col] }) == letters else { return nil }
            restored.append(Puzzle.Entry(word: entry.word, letters: letters, cells: cells,
                                        example: entry.example.map { Puzzle.Example(text: $0[0], fr: $0[1], en: $0[2]) }))
        }
        return Puzzle(unit: unit, entries: restored, grid: board)
    }
}
