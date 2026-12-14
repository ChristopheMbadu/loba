import Foundation
@main struct LeagueTests {
    static func main() throws {
        let iso=ISO8601DateFormatter()
        let d=iso.date(from:"2027-01-03T23:59:00Z")!
        precondition(LeagueWeek.monday(d)=="2026-12-28")
        precondition(LeagueWeek.monday(d.addingTimeInterval(60))=="2027-01-04")
        var week=LeagueWeek(week:LeagueWeek.monday(d))
        precondition(week.add("word",term:" MAJI ",now:d))
        precondition(!week.add("word",term:"maji",now:d))
        for k in ["lesson","runner","radio"] {precondition(week.add(k,now:d))}
        precondition(week.points==32)
        for _ in 0..<100 {
            for k in ["gems","lesson","voice","word"] { _=week.add(k,term:UUID().uuidString,now:d) }
        }
        precondition(week.points==495 && week.events.count==85)
        precondition(!week.add("unsupported",now:d))
        let data=try JSONEncoder().encode(week)
        let restored=try JSONDecoder().decode(LeagueWeek.self,from:data)
        precondition(restored.points==495 && restored.events.first?.id==week.events.first?.id)
        precondition(!String(decoding:data,as:UTF8.self).lowercased().contains("maji"))
        print("Weekly boundary, duplicate words, caps, score and offline replay passed.")
    }
}
