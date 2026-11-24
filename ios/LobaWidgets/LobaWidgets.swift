import SwiftUI
import WidgetKit

/// One moment of the widget's day.
struct StreakEntry: TimelineEntry {
    let date: Date
    let moment: WidgetMoment
    /// 0 crouched, 1 in the air, 2 the mood's own pose: Kapi leaps in whenever the mood changes.
    let hop: Int
}

/// Reads what the app last wrote and lays out the day: a new look at noon, in the late afternoon,
/// at nine in the evening and at midnight, each one greeted by a little leap.
struct StreakProvider: TimelineProvider {
    func placeholder(in context: Context) -> StreakEntry {
        StreakEntry(date: .now, moment: WidgetMoment(WidgetSnapshot(streak: 3, lastActiveDay: WidgetMoment.dayKey(.now), xpDay: WidgetMoment.dayKey(.now), xp: 20, started: true), at: .now), hop: 2)
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : StreakEntry(date: .now, moment: WidgetMoment(WidgetSnapshot.load(), at: .now), hop: 2))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load(), calendar = Calendar.current, now = Date()
        var turns = [now]
        for day in 0...1 {
            guard let start = calendar.date(byAdding: .day, value: day, to: calendar.startOfDay(for: now)) else { continue }
            for hour in WidgetMoment.turns {
                if let turn = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: start), turn > now { turns.append(turn) }
            }
        }
        var entries: [StreakEntry] = []
        for turn in turns.sorted() {
            // A moment past the hour, so the day and the hour are surely the new ones.
            let moment = WidgetMoment(snapshot, at: turn.addingTimeInterval(1))
            for (step, wait) in [0.0, 1.2, 2.4].enumerated() {
                entries.append(StreakEntry(date: turn.addingTimeInterval(wait), moment: moment, hop: step))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct StreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StreakEntry

    var body: some View {
        let moment = entry.moment
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: -2) {
                    Image(systemName: moment.done ? "flame.fill" : "flame").font(.system(size: 15, weight: .bold))
                    Text("\(moment.streak)").font(.system(size: 20, weight: .heavy, design: .rounded)).contentTransition(.numericText(value: Double(moment.streak)))
                }
            }
            .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label("\(moment.streak) \(moment.streakLabel)", systemImage: moment.done ? "flame.fill" : "flame").font(.system(size: 15, weight: .heavy, design: .rounded))
                Text(moment.call).font(.system(size: 13, weight: .bold, design: .rounded))
                Text(moment.line).font(.system(size: 12, weight: .medium, design: .rounded)).lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { Color.clear }
        case .accessoryInline:
            Label("\(moment.streak) \(moment.streakLabel) · \(moment.call)", systemImage: moment.done ? "flame.fill" : "flame")
                .containerBackground(for: .widget) { Color.clear }
        case .systemMedium:
            StreakFaceMedium(moment: moment, hop: entry.hop)
                .containerBackground(for: .widget) { WidgetRiverBackground() }
        default:
            StreakFaceSmall(moment: moment, hop: entry.hop)
                .containerBackground(for: .widget) { WidgetRiverBackground() }
        }
    }
}

struct StreakWidget: Widget {
    static let kind = "StreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: StreakProvider()) { StreakWidgetView(entry: $0) }
            .configurationDisplayName("Kapi")
            .description(Locale.current.language.languageCode?.identifier == "fr" ? "Ta série et un mot de Kapi, tout au long de la journée." : "Your streak and a word from Kapi, all through the day.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

@main
struct LobaWidgets: WidgetBundle {
    var body: some Widget { StreakWidget() }
}
