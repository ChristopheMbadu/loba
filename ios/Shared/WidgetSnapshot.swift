import Foundation

/// What the home-screen widgets know about the learner. The app writes it into the shared container
/// each time the streak, today's XP or the language changes; the widgets only ever read it.
/// Nothing that identifies the learner is in here. Android keeps the same fields in `WidgetSnapshot.kt`.
struct WidgetSnapshot: Codable, Equatable {
    /// The streak as it stood on `lastActiveDay`.
    var streak = 0
    var lastActiveDay: String?
    var freezes = 0
    var goal = 20
    /// The day `xp` was earned on (YYYY-MM-DD, local).
    var xpDay = ""
    var xp = 0
    var french = true
    /// False until someone has started learning on this phone.
    var started = false

    static let group = "group.com.congolingo.loba"
    private static let key = "widget-snapshot"

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.group)?.set(data, forKey: Self.key)
    }
}

/// How the widget should look at one moment: the same snapshot reads differently in the morning,
/// in the evening with the streak still to save, and once today's lesson is done.
struct WidgetMoment: Equatable {
    enum Mood: String, CaseIterable { case away, fresh, hello, waiting, worried, lastCall, proud, rest }

    var mood: Mood
    /// The streak to show at this moment (0 once it has lapsed).
    var streak: Int
    var done: Bool
    var xp: Int
    var goal: Int
    var french: Bool
    /// Whole hours left in the day, for the last call.
    var hoursLeft: Int

    static func dayKey(_ date: Date, _ calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private static func days(from a: String, to b: String) -> Int? {
        let format = DateFormatter()
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = TimeZone(identifier: "UTC")
        format.dateFormat = "yyyy-MM-dd"
        guard let start = format.date(from: a), let end = format.date(from: b) else { return nil }
        return Int((end.timeIntervalSince(start) / 86_400).rounded())
    }

    init(_ snapshot: WidgetSnapshot?, at date: Date, calendar: Calendar = .current) {
        let today = Self.dayKey(date, calendar), hour = calendar.component(.hour, from: date)
        hoursLeft = max(1, 24 - hour)
        guard let s = snapshot, s.started else {
            self.mood = .away; streak = 0; done = false; xp = 0; goal = snapshot?.goal ?? 20; french = snapshot?.french ?? true
            return
        }
        goal = s.goal
        french = s.french
        xp = s.xpDay == today ? s.xp : 0
        done = s.lastActiveDay == today
        // The same rule as the app: a day missed is forgiven while there are freezes to cover it.
        if let last = s.lastActiveDay, let gap = Self.days(from: last, to: today) {
            streak = gap <= 1 || gap - 1 <= s.freezes ? s.streak : 0
        } else {
            streak = 0
        }
        if done { mood = hour >= 21 ? .rest : .proud }
        else if streak == 0 { mood = .fresh }
        else if hour < 12 { mood = .hello }
        else if hour < 17 { mood = .waiting }
        else if hour < 21 { mood = .worried }
        else { mood = .lastCall }
    }

    /// The hours at which the mood can change, so the widget is redrawn then.
    static let turns = [0, 12, 17, 21]

    private func l(_ fr: String, _ en: String) -> String { french ? fr : en }

    /// A word of Lingala, said the way Kapi would say it.
    var call: String {
        switch mood {
        case .away, .hello: "Mbote !"
        case .fresh: "Tobanda !"
        case .waiting: "Yaka !"
        case .worried: "Kobosana te !"
        case .lastCall: "Noki noki !"
        case .proud: "Malamu mingi !"
        case .rest: "Lala malamu"
        }
    }

    var line: String {
        switch mood {
        case .away: l("Ouvre l’appli pour commencer.", "Open the app to begin.")
        case .fresh: l("Commence ta série aujourd’hui.", "Start your streak today.")
        case .hello: l("Ta leçon du jour t’attend.", "Today’s lesson is waiting.")
        case .waiting: l("5 minutes pour garder ta série.", "5 minutes to keep your streak.")
        case .worried: l("Ta série de \(streak) j t’attend encore.", "Your \(streak)-day streak is still waiting.")
        case .lastCall: l("Plus que \(hoursLeft) h pour sauver ta série !", "Only \(hoursLeft) h left to save your streak!")
        case .proud: l("Série à l’abri pour aujourd’hui.", "Streak safe for today.")
        case .rest: l("Repose-toi. À demain !", "Rest now. See you tomorrow!")
        }
    }

    var streakLabel: String { l(streak == 1 ? "jour" : "jours", streak == 1 ? "day" : "days") }

    /// Kapi's pose (or the sleeping elephant, once the day is done and it is late).
    var art: String {
        switch mood {
        case .away, .fresh, .hello: "w-kapi-wave"
        case .waiting: "w-kapi-blink"
        case .worried: "w-kapi-crouch"
        case .lastCall: "w-kapi-land"
        case .proud: "w-kapi-jump"
        case .rest: "w-elephant-rest"
        }
    }
}
