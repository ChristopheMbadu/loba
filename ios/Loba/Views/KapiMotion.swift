import AVFoundation
import SwiftUI

/// A single visible frame plus one in-flight decode. The clock, not decode
/// time, determines the next frame so the score stays in sync on slower phones.
struct KapiMotion: View {
    let clip: KapiClip
    var playScore = true
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(AppStore.self) private var store
    @State private var image: CGImage?
    @State private var missing = false
    @State private var position = 0

    private struct Playback: Equatable {
        let active: Bool
        let still: Bool
        let audible: Bool
    }

    var body: some View {
        let playback = Playback(active: phase == .active, still: still,
                                audible: playScore && clip == .elonga && store.state.sound && !BackgroundMusic.shared.mutedAll)
        ZStack {
            if let image {
                Image(decorative: image, scale: 1).resizable().interpolation(.high).scaledToFit()
            } else if missing {
                Image(clip == .mbote ? "kapi-splash-wave" : "kapi-splash-jump")
                    .resizable().scaledToFit().padding(.vertical, 12)
            }
        }
        .aspectRatio(2.0 / 3, contentMode: .fit)
        .accessibilityHidden(true).allowsHitTesting(false)
        .task(id: playback) { await run(playback) }
    }

    @MainActor
    private func run(_ mode: Playback) async {
        guard mode.active else { return }
        guard let reel = KapiReel(clip) else { missing = true; return }
        if mode.still {
            let poster = await reel.decode(clip.poster)
            if !Task.isCancelled { image = poster; missing = poster == nil }
            return
        }
        guard position < clip.totalFrames else { return }
        var player: AVAudioPlayer?
        if mode.audible, let sound = Bundle.main.url(forResource: clip.rawValue, withExtension: "wav") {
            player = try? AVAudioPlayer(contentsOf: sound)
            player?.prepareToPlay()
        }
        var musicPaused = false
        defer {
            if musicPaused, let player {
                player.stop()
                BackgroundMusic.shared.celebrating(false)
            }
        }
        let base = position
        var start: Double?
        var index = base
        while index < clip.totalFrames, !Task.isCancelled {
            let decoded = await reel.decode(index % clip.frames)
            guard !Task.isCancelled else { return }
            guard let frame = decoded else { missing = true; return }
            if let start {
                let remaining = start + Double(index - base) / 30 - CACurrentMediaTime()
                if remaining > 0 {
                    do { try await Task.sleep(for: .seconds(remaining)) } catch { return }
                }
            } else {
                start = CACurrentMediaTime()
                if let player {
                    player.currentTime = Double(base) / 30
                    musicPaused = true
                    BackgroundMusic.shared.celebrating(true)
                    player.play()
                }
            }
            guard !Task.isCancelled else { return }
            image = frame
            position = index + 1
            let elapsed = CACurrentMediaTime() - (start ?? 0)
            index = max(index + 1, base + Int(elapsed * 30))
        }
        if let start, !Task.isCancelled {
            position = clip.totalFrames
            let tail = start + Double(clip.totalFrames - base) / 30 - CACurrentMediaTime()
            if tail > 0 { try? await Task.sleep(for: .seconds(tail)) }
        }
    }
}

struct ElongaResult: View {
    let achievement: Rules.Celebration
    let reward: Rules.Reward
    let accuracy: Int
    let combo: Int
    let done: () -> Void
    @Environment(AppStore.self) private var store

    private var title: String {
        switch achievement {
        case .unit: return L("Unité terminée !", "Unit complete!")
        case .week: return L("Objectif de la semaine atteint !", "Weekly milestone!")
        case .perfect: return L("Sans faute !", "Perfect lesson!")
        }
    }

    private func score(_ art: String, _ value: String, _ caption: String) -> some View {
        VStack(spacing: 3) {
            if art == "drum" { NgomaDrum(size: 28) }
            else { Image("art-" + art).resizable().scaledToFit().frame(width: 28, height: 28) }
            Text(value).font(.display(27)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
            Text(caption).font(.text(14, .bold)).foregroundStyle(Color(hex: "645780"))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        GeometryReader { geo in
            let height = min(geo.size.width * 1.28, max(208, geo.size.height - (reward.streakExtended ? 345 : 308)), 484)
            ScrollView {
                VStack(spacing: 8) {
                    Text("Elonga !").font(.display(48)).foregroundStyle(Color(hex: "FFDC69"))
                        .shadow(color: .black.opacity(0.32), radius: 3, y: 4)
                        .accessibilityAddTraits(.isHeader)
                    Text(title).font(.display(24)).foregroundStyle(.white)
                    ZStack(alignment: .bottom) {
                        Ellipse().fill(.black.opacity(0.34))
                            .frame(width: height * 0.42, height: height * 0.036)
                            .blur(radius: 6).padding(.bottom, height * 0.045)
                        KapiMotion(clip: .elonga).frame(width: height * 2 / 3, height: height)
                    }
                    VStack(spacing: 12) {
                        HStack(spacing: 0) {
                            score("bolt", "+\(reward.xp)", "XP")
                            score("target", "\(accuracy)%", L("Précision", "Accuracy"))
                            if reward.gems > 0 {
                                score("gem", "+\(reward.gems)", L("Gemmes", "Gems"))
                            } else {
                                score("drum", "×\(combo)", "Ngoma")
                            }
                        }
                        if reward.streakExtended {
                            let days = Rules.visibleStreak(store.state, store.today)
                            HStack(spacing: 6) {
                                Image("art-flame").resizable().frame(width: 20, height: 20)
                                Text(L("Série de \(days) " + (days == 1 ? "jour" : "jours"), "\(days)-day streak"))
                                    .font(.text(17, .heavy))
                            }
                            .padding(.horizontal, 16).padding(.vertical, 6)
                            .background(Color(hex:"FFE29A"), in: Capsule())
                        }
                    }
                    .padding(.vertical, 15).padding(.horizontal, 8)
                    .foregroundStyle(Color(hex:"271946"))
                    .background(Color(hex:"FFFAF1"), in: RoundedRectangle(cornerRadius: 26))
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20).padding(.vertical, 10)
                .frame(maxWidth: 520).frame(maxWidth: .infinity, minHeight: max(0, geo.size.height - 92))
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom) {
                Button(L("Continuer", "Continue"), action: done)
                    .buttonStyle(.chunky(.green)).padding(.horizontal, 20).padding(.vertical, 12).readable(520)
            }
        }
        .background {
            GeometryReader { g in
                Image.radioKinshasa.resizable().scaledToFill()
                    .frame(width: g.size.width, height: g.size.height).clipped()
                    .overlay(LinearGradient(colors: [.black.opacity(0.42), .clear, Color(hex: "210C55").opacity(0.87)], startPoint: .top, endPoint: .bottom))
            }.ignoresSafeArea()
        }
        .onAppear { Haptic.success() }
    }
}
