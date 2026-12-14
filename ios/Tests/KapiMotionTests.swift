import Foundation
import ImageIO

@main
struct KapiMotionTests {
    static func main() async {
        let day = "2026-12-12"
        let lesson = Rules.SessionResult(kind: .lesson, unitId: "greetings", lessonIndex: 0, mistakes: 0, bestCombo: 5)
        var ordinary = lesson
        ordinary.mistakes = 1
        var final = ordinary
        final.lessonIndex = lessonsPerUnit - 1
        func finish(_ state: GameState, _ result: Rules.SessionResult) -> (GameState, Rules.Reward) {
            Rules.completeSession(state, result, 0, day)
        }
        let (after, reward) = finish(GameState(), lesson)
        precondition(reward.celebration == .perfect && after.lessonsDone == 1 && reward.gems == Game.perfectReward)
        precondition(finish(GameState(), ordinary).1.celebration == nil)
        let (completed, unit) = finish(after, final)
        precondition(unit.celebration == .unit && unit.gems == 0 && completed.progress["greetings"] == lessonsPerUnit)
        precondition(finish(completed, final).1.celebration == nil)
        var six = GameState()
        six.streak = 6
        six.lastActiveDay = "2026-12-11"
        let (seven, week) = finish(six, ordinary)
        precondition(week.celebration == .week && seven.streak == 7)
        precondition(finish(seven, ordinary).1.celebration == nil)
        let drill = Rules.SessionResult(kind: .practice, mistakes: 0, bestCombo: 3)
        precondition(finish(six, drill).1.celebration == nil)
        print("Reward rules passed")
        if CommandLine.arguments.count == 2 {
            let bundle = Bundle(path: CommandLine.arguments[1])!
            for clip in [KapiClip.mbote, .elonga] {
                guard let reel = KapiReel(clip, bundle: bundle) else { fatalError("Missing or malformed clip") }
                for frame in 0..<clip.frames {
                    guard let image = await reel.decode(frame) else { fatalError("Frame \(frame)") }
                    precondition(image.width == 640 && image.height == 960 && image.alphaInfo != .none)
                }
                print("Decoded \(clip.frames) frames of \(clip.rawValue)")
            }
        }
    }
}
