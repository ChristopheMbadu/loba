import SwiftUI

// The lesson as a walk through the forest: an okapi follows a stitched trail to a chest, one step per answer,
// and a drum (ngoma, in Lingala and in Swahili) counts the answers given right in a row.

/// The thread colours that tell pairs and pieces apart, in a fixed order.
enum Thread {
    static let all: [Color] = [.sun, .coral, .sky, .leaf, .plum, .cocoa]
    static func color(_ i: Int) -> Color { all[((i % all.count) + all.count) % all.count] }
}

/// The top of a lesson, instead of a progress bar.
struct LessonTrail: View {
    let solved: Int
    let total: Int
    let combo: Int
    /// The answer on screen was wrong.
    let stumbled: Bool
    /// Only one question is left.
    let last: Bool
    @State private var walking = false

    private var progress: Double { total == 0 ? 0 : min(1, Double(solved) / Double(total)) }
    private var hot: Bool { combo >= 3 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height, okapi: CGFloat = 62, chest: CGFloat = 40
            let from = okapi * 0.42, to = w - chest - okapi * 0.2
            let x = from + (to - from) * progress
            ZStack(alignment: .bottomLeading) {
                Canvas { ctx, size in
                    let y = size.height - 8
                    // the forest behind the trail: a low line of bushes
                    for k in 0..<Int(size.width / 26) + 2 {
                        let r = CGFloat([15, 22, 12, 19, 25, 14][k % 6]), bx = CGFloat(k) * 26 - 6
                        ctx.fill(Path(ellipseIn: CGRect(x: bx - r, y: y - r * 1.25, width: r * 2, height: r * 2.5)), with: .color(Color.leaf.opacity(k.isMultiple(of: 2) ? 0.16 : 0.1)))
                    }
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 12)), with: .color(.paper))
                    // the trail still to walk: a row of stitches
                    var ahead = Path()
                    ahead.move(to: CGPoint(x: 2, y: y)); ahead.addLine(to: CGPoint(x: size.width - chest + 4, y: y))
                    ctx.stroke(ahead, with: .color(Color.cocoa.opacity(0.32)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, dash: [7, 8]))
                    // the trail already walked
                    var behind = Path()
                    behind.move(to: CGPoint(x: 2, y: y)); behind.addLine(to: CGPoint(x: x, y: y))
                    ctx.stroke(behind, with: .color(hot ? Color.sun : .leaf), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    // one diamond for every answer
                    guard total > 0, total <= 24 else { return }
                    for i in 1..<max(1, total) {
                        let cx = from + (to - from) * CGFloat(i) / CGFloat(total), r: CGFloat = i <= solved ? 6.5 : 5
                        var d = Path()
                        d.move(to: CGPoint(x: cx - r, y: y)); d.addLine(to: CGPoint(x: cx, y: y - r))
                        d.addLine(to: CGPoint(x: cx + r, y: y)); d.addLine(to: CGPoint(x: cx, y: y + r)); d.closeSubpath()
                        ctx.fill(d, with: .color(i <= solved ? (hot ? Color.sunShade : .leafShade) : .paper))
                        ctx.stroke(d, with: .color(i <= solved ? Color.white : Color.cocoa.opacity(0.45)), lineWidth: 1.5)
                    }
                }
                GoldenChest(open: last, animateOpening: last, size: chest)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                OkapiView(mood: stumbled ? .sad : walking ? (hot ? .run : .walk) : .idle, size: okapi)
                    .offset(x: x - okapi / 2, y: 1)
            }
            .frame(width: w, height: h, alignment: .bottomLeading)
            .animation(.spring(duration: hot ? 0.6 : 0.85, bounce: 0.12), value: solved)
        }
        .frame(height: 64)
        .onChange(of: solved) {
            walking = true
            DispatchQueue.main.asyncAfter(deadline: .now() + (hot ? 0.65 : 0.9)) { walking = false }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Progression de la leçon", "Lesson progress"))
        .accessibilityValue(L("\(solved) sur \(total)", "\(solved) of \(total)"))
    }
}

/// A ngoma: the tall drum, laced with cord.
struct NgomaDrum: View {
    var size: CGFloat = 26
    /// Changes when the drum is struck, to make it jump.
    var beat = 0

    var body: some View {
        Canvas { ctx, canvas in
            ctx.scaleBy(x: canvas.width / 40, y: canvas.height / 40)
            var body = Path()
            body.move(to: CGPoint(x: 6, y: 9)); body.addLine(to: CGPoint(x: 34, y: 9))
            body.addLine(to: CGPoint(x: 28, y: 36)); body.addLine(to: CGPoint(x: 12, y: 36)); body.closeSubpath()
            ctx.fill(body, with: .color(.cocoa))
            var cords = Path()
            let xs: [CGFloat] = [8, 14, 20, 26, 32]
            cords.move(to: CGPoint(x: xs[0], y: 11))
            for (i, x) in xs.enumerated().dropFirst() { cords.addLine(to: CGPoint(x: x - 3 + (i.isMultiple(of: 2) ? 3 : -1), y: i.isMultiple(of: 2) ? 11 : 27)) }
            ctx.stroke(cords, with: .color(.sun), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            ctx.fill(Path(roundedRect: CGRect(x: 11, y: 28, width: 18, height: 4), cornerRadius: 2), with: .color(.coral))
            ctx.fill(Path(ellipseIn: CGRect(x: 4, y: 3, width: 32, height: 12)), with: .color(.sand))
            ctx.stroke(Path(ellipseIn: CGRect(x: 4, y: 3, width: 32, height: 12)), with: .color(.cocoa), lineWidth: 2.5)
        }
        .frame(width: size, height: size)
        .keyframeAnimator(initialValue: 1.0, trigger: beat) { view, scale in view.scaleEffect(scale, anchor: .bottom) } keyframes: { _ in
            SpringKeyframe(1.35, duration: 0.12, spring: .snappy)
            SpringKeyframe(1.0, duration: 0.35, spring: .bouncy)
        }
        .accessibilityHidden(true)
    }
}

/// The drum and the number of answers right in a row, under the trail.
struct NgomaChip: View {
    let combo: Int
    var body: some View {
        HStack(spacing: 5) {
            NgomaDrum(size: 22, beat: combo)
            Text("×\(combo)").font(.display(17)).foregroundStyle(combo >= 3 ? Color.sunShade : .cocoa).contentTransition(.numericText())
        }
        .padding(.leading, 7).padding(.trailing, 10).padding(.vertical, 3)
        .background(Capsule().fill(combo >= 3 ? Color.sunTint : .sand))
        .overlay(Capsule().strokeBorder(Color.cocoa.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("\(combo) bonnes réponses d’affilée", "\(combo) right in a row"))
    }
}

/// Thrown across the screen when the drum reaches 3, 5, 8… in a row.
struct NgomaBanner: View {
    let combo: Int
    var body: some View {
        HStack(spacing: 12) {
            NgomaDrum(size: 46, beat: combo)
            VStack(alignment: .leading, spacing: 0) {
                Text("Ngoma !").font(.display(26)).foregroundStyle(Color.cocoa)
                Text(L("\(combo) d’affilée", "\(combo) in a row")).font(.text(15, .heavy)).foregroundStyle(Color.cocoa.opacity(0.75))
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color.sun))
        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Color.cocoa.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])).padding(5))
        .background(RoundedRectangle(cornerRadius: 20).fill(Color.sunShade).offset(y: 5))
        .rotationEffect(.degrees(-3))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Ngoma ! \(combo) bonnes réponses d’affilée", "Ngoma! \(combo) right in a row"))
    }
}

/// A small square of Kuba cloth. Each pattern is one a weaver could cut into raffia pile: nothing but straight lines.
struct KubaMotif: View {
    let index: Int
    var color: Color = .cocoa
    var size: CGFloat = 28

    var body: some View {
        Canvas { ctx, canvas in
            let s = canvas.width, c = GraphicsContext.Shading.color(color)
            func diamond(_ r: CGFloat) -> Path {
                var p = Path()
                p.move(to: CGPoint(x: s / 2 - r, y: s / 2)); p.addLine(to: CGPoint(x: s / 2, y: s / 2 - r))
                p.addLine(to: CGPoint(x: s / 2 + r, y: s / 2)); p.addLine(to: CGPoint(x: s / 2, y: s / 2 + r)); p.closeSubpath()
                return p
            }
            let w = s * 0.1
            switch ((index % 6) + 6) % 6 {
            case 0: // a diamond inside a diamond
                ctx.stroke(diamond(s * 0.4), with: c, lineWidth: w)
                ctx.fill(diamond(s * 0.17), with: c)
            case 1: // lightning: three chevrons
                for k in 0..<3 {
                    var p = Path(); let y = s * (0.22 + 0.25 * CGFloat(k))
                    p.move(to: CGPoint(x: s * 0.12, y: y + s * 0.1)); p.addLine(to: CGPoint(x: s * 0.37, y: y - s * 0.08))
                    p.addLine(to: CGPoint(x: s * 0.63, y: y + s * 0.1)); p.addLine(to: CGPoint(x: s * 0.88, y: y - s * 0.08))
                    ctx.stroke(p, with: c, style: StrokeStyle(lineWidth: w, lineJoin: .miter))
                }
            case 2: // a draughtboard
                let t = s * 0.76 / 3
                for row in 0..<3 { for col in 0..<3 where (row + col).isMultiple(of: 2) {
                    ctx.fill(Path(CGRect(x: s * 0.12 + CGFloat(col) * t, y: s * 0.12 + CGFloat(row) * t, width: t, height: t)), with: c)
                } }
            case 3: // a cross between four squares
                ctx.fill(Path(CGRect(x: s * 0.42, y: s * 0.12, width: s * 0.16, height: s * 0.76)), with: c)
                ctx.fill(Path(CGRect(x: s * 0.12, y: s * 0.42, width: s * 0.76, height: s * 0.16)), with: c)
                for (x, y) in [(0.14, 0.14), (0.7, 0.14), (0.14, 0.7), (0.7, 0.7)] { ctx.fill(Path(CGRect(x: s * x, y: s * y, width: s * 0.16, height: s * 0.16)), with: c) }
            case 4: // slanting bands
                var clipped = ctx
                clipped.clip(to: Path(CGRect(x: s * 0.12, y: s * 0.12, width: s * 0.76, height: s * 0.76)))
                for k in -2..<5 {
                    var p = Path(); let x = s * 0.26 * CGFloat(k)
                    p.move(to: CGPoint(x: x, y: s)); p.addLine(to: CGPoint(x: x + s, y: 0))
                    clipped.stroke(p, with: c, lineWidth: w)
                }
            default: // squares inside squares
                for inset in [0.14, 0.32] { ctx.stroke(Path(CGRect(x: s * inset, y: s * inset, width: s * (1 - 2 * inset), height: s * (1 - 2 * inset))), with: c, lineWidth: w) }
                ctx.fill(Path(CGRect(x: s * 0.44, y: s * 0.44, width: s * 0.12, height: s * 0.12)), with: c)
            }
        }
        .frame(width: size, height: size)
        .background(RoundedRectangle(cornerRadius: size * 0.22).fill(color.opacity(0.16)))
        .accessibilityHidden(true)
    }
}

/// The number or letter of a choice, set in a diamond.
struct DiamondBadge: View {
    let text: String
    var color: Color = .cocoa
    var filled = false
    var body: some View {
        Text(text).font(.text(14, .heavy)).foregroundStyle(filled ? Color.white : color)
            .frame(width: 32, height: 32)
            .background {
                RoundedRectangle(cornerRadius: 6).fill(filled ? color : Color.paper)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(color.opacity(filled ? 1 : 0.55), lineWidth: 2))
                    .frame(width: 24, height: 24).rotationEffect(.degrees(45))
            }
    }
}

/// The chest stays anchored while its clasp lifts and its hinged lid opens.
struct GoldenChest: View {
    let open: Bool
    let animateOpening: Bool
    let size: CGFloat
    var locked = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = 0

    var body: some View {
        let moving = open && animateOpening && !reduceMotion
        let frame = open ? (moving ? phase : 2) : 0
        ZStack {
            Art(name: ["chest", "chestUnlock", "chestOpen"][frame], size: size)
                .id(frame).transition(.opacity)
        }
            .saturation(locked ? 0.18 : 1)
            .overlay(alignment: .bottomTrailing) {
                if locked {
                    Image(systemName: "lock.fill").font(.system(size: size * 0.18))
                        .foregroundStyle(.white).padding(4).background(Color.cocoa, in: Circle())
                }
            }
            .task(id: moving) {
                phase = 0
                guard moving else { return }
                do {
                    try await Task.sleep(for: .milliseconds(180))
                    withAnimation(.easeOut(duration: 0.15)) { phase = 1 }
                    try await Task.sleep(for: .milliseconds(300))
                    withAnimation(.easeOut(duration: 0.34)) { phase = 2 }
                } catch { return }
            }
            .accessibilityHidden(true)
    }
}
