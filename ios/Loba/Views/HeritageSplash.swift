import SwiftUI
import Lottie

/// The launch screen: Kapi's hello. Three okapi stripes part, Kapi peeks out, leaps, lands, and the name
/// settles under it with a "Mbote!". The animation is the app's own (`kapi-splash.json` and its pictures);
/// it plays once and rests on its last frame until the app is ready.
struct SplashView: View {
    /// The cream the animation is painted on, so the screen is one colour whatever its shape.
    static let ground = Color(hex: "FBF3E5")

    var body: some View {
        ZStack {
            Self.ground
            KapiSplash().padding(.vertical, 8)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Mbote ! CongoLingo. Nos langues. Nos histoires. Chargement.", "Mbote! CongoLingo. Our languages. Our stories. Loading."))
    }
}

/// Plays the launch animation natively, once. With motion off it shows the last frame straight away.
private struct KapiSplash: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        var scene: LottieAnimation?
        if let url = Bundle.main.url(forResource: "kapi-splash", withExtension: "json"), var text = try? String(contentsOf: url, encoding: .utf8) {
            // The tagline is a picture of lettering, so French has its own.
            if AppStore.shared.state.ui == .fr { text = text.replacingOccurrences(of: "kapi-splash-tagline.png", with: "kapi-splash-tagline-fr.png") }
            scene = try? LottieAnimation.from(data: Data(text.utf8))
        }
        let animation = LottieAnimationView(animation: scene, imageProvider: BundleImageProvider(bundle: .main, searchPath: nil))
        animation.contentMode = .scaleAspectFit
        animation.loopMode = .playOnce
        animation.backgroundBehavior = .pauseAndRestore
        animation.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(animation)
        NSLayoutConstraint.activate([
            animation.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            animation.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            animation.topAnchor.constraint(equalTo: container.topAnchor),
            animation.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        if Motion.still { animation.currentProgress = 1 } else { animation.play() }
        return container
    }

    func updateUIView(_ view: UIView, context: Context) {}

    static func dismantleUIView(_ view: UIView, coordinator: ()) {
        (view.subviews.first as? LottieAnimationView)?.stop()
    }
}
