import Foundation
import CryptoKit

struct LeagueEvent: Codable {
    let id, day, kind: String
    let term: String?
    static let games: Set<String> = ["runner","gems","river","wires","heritage","academy","numbers","map","puzzle","guess","beats","market"]
    static let practice: Set<String> = ["review","radio","book","voice","phrase","story"]
    var group: String { Self.games.contains(kind) ? "games" : Self.practice.contains(kind) ? "practice" : kind }
    var value: Int { ["word":5,"lesson":15,"games":4,"practice":3][group] ?? 0 }
    var limit: Int { ["word":50,"lesson":10,"games":15,"practice":10][group] ?? 0 }
    static func digest(_ text:String) -> String {
        SHA256.hash(data: Data(text.trimmingCharacters(in:.whitespacesAndNewlines).lowercased().precomposedStringWithCanonicalMapping.utf8)).map {String(format:"%02x",$0)}.joined()
    }
}

struct LeagueWeek: Codable {
    static var calendar: Calendar {
        var c=Calendar(identifier:.iso8601)
        c.timeZone=TimeZone(secondsFromGMT:0)!
        return c
    }
    static func day(_ date:Date) -> String {
        let c=calendar.dateComponents([.year,.month,.day], from:date)
        return String(format:"%04d-%02d-%02d",c.year!,c.month!,c.day!)
    }
    static func monday(_ date:Date) -> String { day(calendar.dateInterval(of:.weekOfYear,for:date)!.start) }
    var week:String
    var events:[LeagueEvent]=[]
    var joined=false
    var points:Int { events.reduce(0){$0+$1.value} + Set(events.map(\.day)).count*5 }
    func count(_ group:String)->Int { events.filter{$0.group==group}.count }
    mutating func add(_ kind:String, term:String?=nil, now:Date=Date()) -> Bool {
        let hash=kind=="word" ? term.map(LeagueEvent.digest) : nil
        if kind=="word" && (hash==nil || hash==LeagueEvent.digest("") || events.contains(where:{$0.term==hash})){return false}
        let ev=LeagueEvent(id:UUID().uuidString,day:Self.day(now),kind:kind,term:hash)
        guard events.filter({$0.day==ev.day && $0.group==ev.group}).count < ev.limit else { return false }
        events.append(ev)
        return true
    }
}

struct LeagueReply: Decodable {
    struct Row: Decodable, Identifiable {
        let alias:String
        var id:String { alias }
        let points,words,lessons,games,days,rank,wordRank,total:Int
        let mine:Bool
    }
    struct Duel: Decodable {
        let alias,outcome:String
        let mine,theirs:Int
    }
    let board:[Row]
    let week:String
    let ticket:String?
    let duel:Duel?
    var me:Row? { board.first{$0.mine} }
}

