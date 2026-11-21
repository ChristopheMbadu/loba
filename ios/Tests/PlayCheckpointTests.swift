import Foundation

@main struct PlayCheckpointTests {
    static func roundTrip<T: Codable>(_ value: T) throws -> T {
        // A new decoder reads bytes from disk, just as a later launch reads its saved draft.
        let path = URL(fileURLWithPath: "/tmp/congolingo-checkpoint-test.json")
        try JSONEncoder().encode(value).write(to: path, options: .atomic)
        return try JSONDecoder().decode(T.self, from: Data(contentsOf: path))
    }
    static func main() throws {
        let words = ["Mbote", "Matɔndi", "Mai", "Ndako", "Tata", "Mama"].map { Word(term: $0, fr: "FR \($0)", en: "EN \($0)", audio: nil) }
        let sentence = Sentence(fr: "Bonjour maman", en: "Hello mother", answer: "Mbote Mama", distractors: ["Mai"])
        let kinds: [Exercise.Kind] = [.meaning(words[0], options: words, isNew: true), .term(words[0], options: words),
            .listen(words[0], options: words), .match(words), .build(sentence, tiles: ["Mama", "Mai", "Mbote"]), .type(words[0])]
        var session = LessonSession(kinds.enumerated().map { Exercise(id: "e\($0.offset)", kind: $0.element) })
        session.grade(.wrong)
        let saved = try roundTrip(LessonCheckpoint(session: session, draft: LessonDraft(answer: .choice(words[1]))))
        precondition(saved.valid && saved.session.index == 0 && saved.session.mistakes == 1 && saved.session.status == .wrong)
        precondition(saved.session.queue.map(\.id) == session.queue.map(\.id) && saved.session.queue.last!.retry)
        precondition(saved.draft.answer == .choice(words[1]))
        var resumed = saved.session
        resumed.grade(.correct) // Restoring a graded answer must not score it again.
        precondition(resumed.solved == 0 && resumed.mistakes == 1)
        resumed.next(); precondition(resumed.index == 1 && resumed.status == .answering)
        for answer in [LessonAnswer.tiles(["Mbote", "Mama"]), .text("Mbɔ́te"), .matched] {
            let copy = try roundTrip(LessonDraft(answer: answer, matched: [0, 2], meaningOrder: [2, 0, 1]))
            precondition(copy.answer == answer && copy.matched == [0, 2] && copy.meaningOrder == [2, 0, 1])
        }
        let match = LessonSession([Exercise(id: "match", kind: .match(words))])
        let partial = try roundTrip(LessonCheckpoint(session: match, draft: LessonDraft(matched: [0, 2], meaningOrder: [5, 1, 4, 0, 2, 3])))
        precondition(partial.valid && partial.draft.matched == [0, 2] && partial.draft.meaningOrder == [5, 1, 4, 0, 2, 3])
        var invalid = partial; invalid.session.index = -1; precondition(!invalid.valid)
        invalid = partial; invalid.session.index = 1; precondition(!invalid.valid)
        invalid = partial; invalid.draft.matched = [99]; precondition(!invalid.valid)
        invalid = partial; invalid.draft.meaningOrder = [0, 0, 1]; precondition(!invalid.valid)
        let unit = Unit(id: "u1", language: "ln", position: 0, title: "Mots", titleEn: "Words", icon: "", tip: "", words: words, sentences: [sentence])
        var rng = SystemRandomNumberGenerator()
        let puzzle = Puzzle.make(unit: unit, of: [unit], using: &rng)!
        let found = Array(puzzle.entries.prefix(2).map(\.id)), hinted: Set<String> = [puzzle.entries[1].id]
        let checkpoint = try roundTrip(PuzzleCheckpoint(puzzle: puzzle, found: found, hinted: hinted))
        let back = checkpoint.restore(unit: unit)!
        precondition(back.grid == puzzle.grid && back.entries == puzzle.entries && checkpoint.found == found && checkpoint.hinted == hinted)
        let completed = PuzzleCheckpoint(puzzle: puzzle, found: puzzle.entries.map(\.id), hinted: [])
        precondition(completed.restore(unit: unit) == nil)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(checkpoint)) as! [String: Any]
        json["grid"] = ["bad"]
        let corrupt = try JSONDecoder().decode(PuzzleCheckpoint.self, from: JSONSerialization.data(withJSONObject: json))
        precondition(corrupt.restore(unit: unit) == nil)
        let key = PlayCheckpoint.key(owner: "a@example.com", language: "ln", activity: "lesson:u1:0")
        precondition(key == PlayCheckpoint.key(owner: "A@EXAMPLE.COM", language: "ln", activity: "lesson:u1:0"))
        precondition(key != PlayCheckpoint.key(owner: "b@example.com", language: "ln", activity: "lesson:u1:0"))
        precondition(key != PlayCheckpoint.key(owner: "a@example.com", language: "sw", activity: "lesson:u1:0"))
        precondition(key != PlayCheckpoint.key(owner: "a@example.com", language: "ln", activity: "lesson:u1:1"))
        print("Checkpoint tests passed: exercise queue/retries, answers, partial pairs/order, exact puzzle/hints, corrupt/completed drafts, account/language/activity isolation")
    }
}
