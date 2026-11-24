import SwiftUI

/// The land the app is set in: the sky over the Congo basin, a volcano of the Virunga far off,
/// the forest with its palms, and the river. Android draws the same picture in `Scenery.kt`.
struct Scenery: View {
    /// How much of the height the river takes, from the bottom. Zero leaves the forest floor.
    var water: CGFloat = 0.2
    var sun = true

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height, disc = min(w, h) * 0.2
            ZStack {
                LinearGradient(colors: [Color(hex: "bfe3fb"), Color(hex: "e1f1fd"), Color(hex: "fff0cc")], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.8))
                if sun {
                    ZStack {
                        SunRays().frame(width: disc * 1.9, height: disc * 1.9)
                        Circle().fill(Color.sun).frame(width: disc, height: disc).shadow(color: .sun.opacity(0.6), radius: 18)
                    }
                    .position(x: w * 0.77, y: h * 0.24)
                }
                DaySky()
                Canvas { ctx, size in Land.draw(ctx, size, ground: size.height * (1 - water)) }
                if water > 0 {
                    River().frame(height: h * water)
                        .overlay(alignment: .top) { Rectangle().fill(Color.sand).frame(height: 5) }
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

enum Land {
    private static let far = Color(hex: "a9dcc4"), mid = Color(hex: "63cc94"), near = Color(hex: "2bb673"), front = Color(hex: "1f9259")
    private static let frond = Color(hex: "18784a"), trunk = Color(hex: "7a4a2a")

    /// The same "random" number every time, so the forest does not move between frames.
    private static func chance(_ i: Int) -> CGFloat {
        let v = sin(Double(i) * 12.9898) * 43758.5453
        return CGFloat(v - floor(v))
    }

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, ground: CGFloat) {
        let w = size.width, h = size.height

        // the far range, with one volcano smoking gently
        var range = Path()
        range.move(to: CGPoint(x: 0, y: ground))
        range.addLine(to: CGPoint(x: 0, y: ground - h * 0.2))
        range.addQuadCurve(to: CGPoint(x: w * 0.12, y: ground - h * 0.24), control: CGPoint(x: w * 0.06, y: ground - h * 0.27))
        range.addQuadCurve(to: CGPoint(x: w * 0.27, y: ground - h * 0.43), control: CGPoint(x: w * 0.2, y: ground - h * 0.27))
        range.addLine(to: CGPoint(x: w * 0.35, y: ground - h * 0.43))
        range.addQuadCurve(to: CGPoint(x: w * 0.52, y: ground - h * 0.23), control: CGPoint(x: w * 0.42, y: ground - h * 0.27))
        range.addQuadCurve(to: CGPoint(x: w * 0.74, y: ground - h * 0.27), control: CGPoint(x: w * 0.63, y: ground - h * 0.34))
        range.addQuadCurve(to: CGPoint(x: w, y: ground - h * 0.21), control: CGPoint(x: w * 0.88, y: ground - h * 0.18))
        range.addLine(to: CGPoint(x: w, y: ground))
        range.closeSubpath()
        ctx.fill(range, with: .color(far))
        for (k, puff) in [(0.31, 0.47, 0.022), (0.335, 0.52, 0.03), (0.37, 0.57, 0.038)].enumerated() {
            var c = ctx
            c.opacity = 0.75 - Double(k) * 0.18
            let r = w * puff.2
            c.fill(Path(ellipseIn: CGRect(x: w * puff.0 - r, y: ground - h * puff.1 - r, width: r * 2, height: r * 2)), with: .color(.white))
        }

        // two rows of forest canopy
        func canopy(_ lift: CGFloat, _ color: Color, _ seed: Int, _ scale: CGFloat) {
            var x: CGFloat = -w * 0.04, i = seed
            var row = Path()
            while x < w * 1.06 {
                let r = w * (0.045 + chance(i) * 0.05) * scale
                row.addEllipse(in: CGRect(x: x - r, y: ground - h * lift - r, width: r * 2, height: r * 2))
                x += r * 1.25
                i += 1
            }
            row.addRect(CGRect(x: 0, y: ground - h * lift, width: w, height: h * lift + 1))
            ctx.fill(row, with: .color(color))
        }
        canopy(0.13, mid, 3, 1.15)

        // palms standing above the near trees
        for (k, at) in [0.09, 0.56, 0.93].enumerated() {
            let base = CGPoint(x: w * at, y: ground - h * 0.05), lean = w * (k == 1 ? 0.03 : -0.02), tall = h * (0.2 + chance(k + 40) * 0.07)
            let top = CGPoint(x: base.x + lean, y: base.y - tall)
            var stem = Path()
            stem.move(to: base)
            stem.addQuadCurve(to: top, control: CGPoint(x: base.x - lean * 0.6, y: base.y - tall * 0.5))
            ctx.stroke(stem, with: .color(trunk), style: StrokeStyle(lineWidth: max(4, w * 0.012), lineCap: .round))
            let reach = max(22, w * 0.085)
            for degrees in [-168.0, -138, -108, -72, -42, -12] {
                let a = degrees * .pi / 180, tip = CGPoint(x: top.x + cos(a) * reach, y: top.y + sin(a) * reach * 0.62 + reach * 0.32)
                var leaf = Path()
                leaf.move(to: top)
                leaf.addQuadCurve(to: tip, control: CGPoint(x: top.x + cos(a) * reach * 0.62, y: top.y + sin(a) * reach * 0.9 - reach * 0.12))
                ctx.stroke(leaf, with: .color(frond), style: StrokeStyle(lineWidth: max(4, w * 0.014), lineCap: .round))
            }
        }

        canopy(0.065, near, 17, 1)
        canopy(0.018, front, 31, 0.62)
    }
}

/// Cloth sewn on: a fill, and a row of stitches just inside the edge.
struct Patch: ViewModifier {
    var fill: Color = .white
    var radius: CGFloat = 22
    var thread: Color = .cocoa
    /// A hard shadow, as if the patch stood proud of the cloth beneath it.
    var lift: CGFloat = 5

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: max(2, radius - 5)).strokeBorder(thread.opacity(0.32), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])).padding(5))
            .background(RoundedRectangle(cornerRadius: radius).fill(Color.cocoa.opacity(0.22)).offset(y: lift))
            .padding(.bottom, lift)
    }
}

extension View {
    func patch(_ fill: Color = .white, radius: CGFloat = 22, thread: Color = .cocoa, lift: CGFloat = 5) -> some View {
        modifier(Patch(fill: fill, radius: radius, thread: thread, lift: lift))
    }
}

/// The faint weave of raffia, under whole screens.
struct RaffiaGround: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.paper))
            var rows = Path(), columns = Path()
            for y in stride(from: 0, through: size.height, by: 7) { rows.move(to: CGPoint(x: 0, y: y)); rows.addLine(to: CGPoint(x: size.width, y: y)) }
            for x in stride(from: 0, through: size.width, by: 7) { columns.move(to: CGPoint(x: x, y: 0)); columns.addLine(to: CGPoint(x: x, y: size.height)) }
            ctx.stroke(rows, with: .color(Color.cocoa.opacity(0.028)), lineWidth: 1)
            ctx.stroke(columns, with: .color(Color.cocoa.opacity(0.018)), lineWidth: 1)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A heading with a woven diamond in front of it.
struct ClothTitle: View {
    let text: String
    var size: CGFloat = 30
    var body: some View {
        HStack(spacing: 10) {
            KubaMotif(index: 0, color: .cocoa, size: size * 0.9)
            Text(text).font(.display(size)).foregroundStyle(Color.ink)
        }
        .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }
}
