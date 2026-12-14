import SwiftUI
import ImageIO

struct KapiArrival: View {
    let course: String
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var moving = false
    private let ink = Color(hex: "191330")
    private let gold = Color(hex: "FFCF49")
    private let cream = Color(hex: "FFF6DE")

    // These standalone PNGs ship beside the Unity resources, outside Assets.car.
    private static func artwork(_ name: String) -> Image? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        return Image(decorative: image, scale: 1)
    }

    private static let scene = artwork("KapiWelcome") ?? GameArt.image("runner")
    private static let logo = artwork("KapiTitle")
    private var greeting: String {
        switch course {
        case "ln": return "Mbote!"
        case "sw": return "Habari!"
        default: return L("Salut !", "Hello!")
        }
    }

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = geo.size.width
            let unit = min(w / 380, h / 660)
            let top = geo.safeAreaInsets.top
            let bottom = geo.safeAreaInsets.bottom
            ZStack {
                Self.scene.resizable().interpolation(.high).scaledToFill()
                    .frame(width: w, height: h + top + bottom)
                    .clipped().offset(y: (bottom - top) / 2)
                    .accessibilityHidden(true)
                LinearGradient(stops: [
                    .init(color: ink.opacity(0.28), location: 0),
                    .init(color: .clear, location: 0.28),
                    .init(color: .clear, location: 0.68),
                    .init(color: ink.opacity(0.87), location: 0.89),
                    .init(color: ink, location: 1)
                ], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                VStack(spacing: 0) {
                    if let logo = Self.logo {
                        logo.resizable().scaledToFit()
                            .frame(width: min(w * 0.90, h * 0.49))
                            .shadow(color: ink.opacity(0.65), radius: 6, y: 6)
                            .accessibilityLabel("Kapi Run, Kinshasa 2184")
                    } else {
                        Text("Kapi Run").font(.display(52)).foregroundStyle(cream)
                    }
                    Spacer()
                    Text(greeting).font(.display(min(42,h * 0.054))).foregroundStyle(cream)
                        .shadow(color: ink, radius: 2, y: 3)
                    if course == "ln" || course == "sw" {
                        Text(L("Bonjour !", "Hello!")).font(.text(19,.heavy)).foregroundStyle(gold)
                    }
                    HStack(spacing: 9) {
                        ForEach(0..<2, id: \.self) { i in
                            if i == 1 {
                                Text(L("En route pour Kinshasa…", "Entering Kinshasa…"))
                                    .font(.text(15,.bold)).foregroundStyle(cream).layoutPriority(1)
                            }
                            KubaBand(color: gold, background: .clear, height: 11)
                                .frame(maxWidth: 66).clipped()
                                .opacity(moving ? 1 : 0.58)
                                .animation(still ? nil : .easeInOut(duration: 0.8).repeatForever(), value: moving)
                        }
                    }.padding(.top, 12).padding(.horizontal, 16)
                }
                .multilineTextAlignment(.center).minimumScaleFactor(0.8)
                .padding(.top, max(57 * unit, h * 0.085) + 1.5 * unit).padding(.bottom, max(14,h * 0.03))
                .frame(width: w, height: h)
            }
            .frame(width: w, height: h)
            .overlay(alignment: .topLeading) {
                Button(action: close) {
                    Image(systemName: "xmark").font(.headline.bold()).foregroundStyle(ink)
                        .frame(width: 44,height: 44).background(cream, in: Circle())
                        .compositingGroup().shadow(color: ink.opacity(0.7),radius: 0,y: 3)
                }.accessibilityLabel(L("Fermer", "Close")).padding(.leading,14).padding(.top,5)
            }
            .onAppear { moving = !still }
        }.background(ink.ignoresSafeArea())
    }
}
