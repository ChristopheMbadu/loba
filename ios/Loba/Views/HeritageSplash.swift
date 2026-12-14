import SwiftUI

struct SplashView: View {
    static let ground = Color(hex:"210C55")
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(AppStore.self) private var store
    @State private var start = Date()
    @State private var entered = false
    let skip: () -> Void
    let play: (RadioMix) -> Void

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            let height = min(h, w * 2.20)
            let top = (h - height) / 2
            let logo = min(w * 0.84, height * 0.46)
            let kapi = height * 0.584
            ZStack {
                Self.ground
                Image.radioKinshasa.resizable().scaledToFill().frame(width:w,height:h).clipped()
                    .scaleEffect(entered && !still ? 1 : 1.045)
                    .animation(still ? nil : .easeOut(duration:5.6), value:entered)
                RadioLights(start:start,still:still)
                Ellipse().fill(Color.black.opacity(0.52)).frame(width:kapi * 0.48,height:kapi * 0.055)
                    .blur(radius:8).position(x:w/2,y:top + height * 0.806)
                KapiMotion(clip: .mbote)
                    .frame(width:kapi * 2/3,height:kapi)
                    .position(x:w/2,y:top + height * 0.55)
                Image("splash-wordmark").resizable().interpolation(.high).scaledToFit().frame(width:logo)
                    .scaleEffect(entered || still ? 1 : 0.72)
                    .animation(still ? nil : .spring(duration:0.86,bounce:0.36),value:entered)
                    .position(x:w/2,y:top + height*0.155)
                Image("kapi-greeting-badge").resizable().interpolation(.high).scaledToFit()
                    .frame(width:logo*0.48).rotationEffect(.degrees(-4))
                    .scaleEffect(entered || still ? 1 : 0.1).opacity(entered || still ? 1 : 0)
                    .animation(still ? nil : .spring(duration:0.57,bounce:0.4).delay(0.35),value:entered)
                    .position(x:w/2,y:top + height*0.238)
                Button(action:skip) {
                    Color.clear.frame(width:w,height:h).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(L("Passer l’accueil","Skip greeting"))
                if store.admitted, store.ready, store.state.onboarded, let mix = store.todaysMix(), height >= 620 {
                    Button { play(mix) } label: { RadioBanner(mix:mix) }
                        .buttonStyle(.plain).frame(width:min(w*0.84, 380))
                        .position(x:w/2,y:top + height*0.899)
                        .transition(.opacity.combined(with:.move(edge:.bottom)))
                } else {
                    Text(L("Toucher pour continuer", "Tap to continue")).font(.text(16,.heavy))
                        .foregroundStyle(.white).padding(.vertical,9).padding(.horizontal,20)
                        .background(Self.ground.opacity(0.62),in:Capsule())
                        .position(x:w/2,y:top+height*0.9).allowsHitTesting(false).accessibilityHidden(true)
                }
            }.frame(width:w,height:h).clipped().onAppear { entered = true }
        }.ignoresSafeArea()
    }
}

private struct RadioLights: View {
    let start: Date
    let still: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval:1/30,paused:still)) { now in
            Canvas { context, size in
                let t = still ? 0 : now.date.timeIntervalSince(start)
                for i in 0..<28 {
                    let a = Double(i) * 2.39996
                    let x = size.width * (0.5 + 0.45 * sin(a + 0.05*t))
                    let y = size.height * (0.12 + 0.67 * (Double((i*13)%29)/29) + 0.014 * cos(t + a))
                    let r = (1.3 + 0.9 * cos(a + t*2.4)) * size.width / 400
                    let point = CGPoint(x:x,y:y)
                    let light = Gradient(colors:[.yellow.opacity(0.55),.orange.opacity(0)])
                    context.fill(Path(ellipseIn:CGRect(x:x-r*5,y:y-r*5,width:r*10,height:r*10)),
                                 with:.radialGradient(light,center:point,startRadius:0,endRadius:r*5))
                    context.fill(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)),with:.color(.white))
                }
            }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
}
