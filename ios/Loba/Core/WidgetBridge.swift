import Foundation
import WidgetKit

/// Tells the home-screen widgets what they need to know, whenever it changes.
enum WidgetBridge {
    private static var last: WidgetSnapshot?

    static func publish(_ state: GameState, started: Bool) {
        let snapshot = WidgetSnapshot(
            streak: state.streak, lastActiveDay: state.lastActiveDay, freezes: state.freezes, goal: state.goal,
            xpDay: state.daily.day, xp: state.daily.xp, french: state.ui == .fr, started: started
        )
        guard snapshot != last else { return }
        last = snapshot
        snapshot.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
