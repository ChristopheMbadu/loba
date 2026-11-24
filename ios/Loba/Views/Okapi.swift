import SwiftUI

/// The okapi, Kapi: the learner's companion on the lesson trail. It lives only in the Ituri forest of the DR Congo.
/// It bounds along the trail, faster on a streak, leaps when it cheers, laughs now and then while it waits,
/// and hangs its head after a miss. The drawings are the app's own artwork, played from `Sprites.swift`.
struct OkapiView: View {
    enum Mood { case idle, walk, run, cheer, sad }
    var mood: Mood = .idle
    var size: CGFloat = 120

    var body: some View {
        Group {
            switch mood {
            case .idle: SpriteView(clip: .okapiLaugh, size: size * 0.9, pause: 3.6)
            case .walk: SpriteView(clip: .okapiJump, size: size * 0.9)
            case .run: SpriteView(clip: .okapiJump, size: size * 0.9, speed: 1.5)
            case .cheer: SpriteView(clip: .okapiJump, size: size * 0.9, speed: 1.15)
            case .sad: SpriteView(clip: .okapiLaugh, size: size * 0.9, still: true).rotationEffect(.degrees(7), anchor: .bottom).saturation(0.6)
            }
        }
        // The feet stand where the earlier drawing's did, so nothing around the okapi had to move.
        .padding(.bottom, size * 0.064)
        .frame(width: size, height: size, alignment: .bottom)
        .accessibilityHidden(true)
    }
}
