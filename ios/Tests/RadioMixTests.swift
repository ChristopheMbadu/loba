import Foundation
@main struct RadioMixTests {
    static func main() throws {
        let terms = ["Mbote","Matondo","Sango nini?","Nzela","Kende malamu"]
        let pool = terms.enumerated().map { Word(term:$1,fr:"mot " + String($0),en:"word " + String($0),audio:nil) }
        var s = GameState()
        let today = "2026-12-12"
        let now = 10000.0
        s.words["ln:Nzela"] = WordStat(level: 0, misses: 3, due: 0)
        s.words["ln:Mbote"] = WordStat(level: 1, misses: 1, due: 0)
        s.words["sw:Matondo"] = WordStat(level: 0, misses: 80, due: 0)
        let first = RadioMix.make(s,pool:pool,day:today,now:now)!
        precondition(first.words[0].term == "Nzela" && first.words[1].term == "Mbote")
        precondition(first.clip(pool[2]) == "kc_sango_nini")
        precondition(RadioMix.make(s,pool:[pool[0],pool[1],pool[0]],day:today,now:now) == nil)
        let week = (10...16).map { day in
            RadioMix.make(GameState(),pool:pool,day:"2026-12-\(day)",now:now)!.draft.terms
        }
        precondition(Set(week).count > 1)
        for mask in 0..<64 {
            var mix = first
            while let target = mix.target {
                precondition(Set(mix.order) == Set(0...2))
                let selection = (target + ((mask >> mix.turn) & 1)) % 3
                precondition(mix.answer(selection))
                if !mix.finished {
                    let data = try JSONEncoder().encode(mix.draft)
                    let restored = try JSONDecoder().decode(RadioMix.Draft.self, from:data)
                    let back = RadioMix.make(s,pool:pool.reversed(),day:today,now:now,saved:restored)!
                    precondition(back.target == mix.target && back.order == mix.order)
                }
            }
            precondition(mix.turn == 6 - mix.firstPass && !mix.answer(0))
            let done = mix.settle(s,now:now,today:today)
            precondition(done.hearts == s.hearts && done.xp == (mask & 7 == 0 ? 13 : 8) && done.lessonsDone == 1)
            precondition(mix.settle(done,now:now,today:today) == done)
            let replay = RadioMix.make(done,pool:pool,day:today,now:now,saved:mix.draft)!
            precondition(replay.finished)
        }
        print("Kapi Radio: all 64 answer paths, draft replay, scheduling and rewards passed")
    }
}
