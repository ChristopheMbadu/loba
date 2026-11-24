import SwiftUI

/// The colours and lettering of the widgets: the app's paper, cocoa and bright cloth colours.
/// Kept here, apart from the app's own theme, because this file is also built into the widget extension.
enum WidgetLook {
    static func rgb(_ hex: UInt32) -> Color { Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255) }
    static let ink = rgb(0x2a2540), cocoa = rgb(0x5a3a22), paper = rgb(0xfff6e6), sand = rgb(0xf3e3c3)
    static let sun = rgb(0xffc22e), sunTint = rgb(0xfff4d6), coral = rgb(0xf0524f), leaf = rgb(0x2bb673), skyTint = rgb(0xe1f1fd)

    private static let registered: Bool = {
        for name in ["Fredoka", "Nunito"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
        }
        return true
    }()

    private static func variable(_ family: String, _ size: CGFloat, _ weight: CGFloat) -> Font {
        _ = registered
        let wght = 2003265652 // the 'wght' axis of a variable font
        let descriptor = UIFontDescriptor(fontAttributes: [.family: family, kCTFontVariationAttribute as UIFontDescriptor.AttributeName: [wght: weight]])
        return Font(UIFont(descriptor: descriptor, size: size))
    }

    static func display(_ size: CGFloat) -> Font { variable("Fredoka", size, 650) }
    static func text(_ size: CGFloat, heavy: Bool = false) -> Font { variable("Nunito", size, heavy ? 850 : 700) }

}

struct WidgetRiverBackground: View {
    var body: some View {
        GeometryReader { bounds in
            Image(decorative: "widget-river").resizable().scaledToFill()
                .frame(width: bounds.size.width, height: bounds.size.height)
                .clipped()
        }
    }
}

/// The flame and the number of days.
struct WidgetStreak: View {
    let moment: WidgetMoment
    var size: CGFloat = 34

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Image(moment.streak > 0 && (moment.done || moment.mood != .fresh) ? "w-flame" : "w-flameOff")
                .resizable().scaledToFit().frame(width: size * 0.82, height: size * 0.82)
                .saturation(moment.done || moment.streak == 0 ? 1 : 0.55)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - size * 0.1 }
            Text("\(moment.streak)").font(WidgetLook.display(size)).contentTransition(.numericText(value: Double(moment.streak)))
            Text(moment.streakLabel).font(WidgetLook.text(size * 0.36, heavy: true)).opacity(0.75)
        }
        .foregroundStyle(WidgetLook.ink)
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

/// Kapi (or the sleeping elephant). `hop` plays the little leap that greets each change of mood:
/// 0 crouched, 1 in the air, anything else the pose itself.
struct WidgetMascot: View {
    let moment: WidgetMoment
    var hop = 2

    var body: some View {
        let leaping = moment.mood != .rest && moment.mood != .away
        let name = !leaping || hop > 1 ? moment.art : hop == 0 ? "w-kapi-crouch" : "w-kapi-jump"
        Image(name).resizable().scaledToFit()
            .offset(y: leaping && hop == 1 ? -8 : 0)
            .id(name).transition(.push(from: .bottom))
            .accessibilityHidden(true)
    }
}

/// The small square widget: the streak, a word from Kapi, and Kapi.
struct StreakFaceSmall: View {
    let moment: WidgetMoment
    var hop = 2

    var body: some View {
        let ink = WidgetLook.ink
        ZStack(alignment: .bottomTrailing) {
            WidgetMascot(moment: moment, hop: hop).frame(height: 76).offset(x: 6, y: 8)
            VStack(alignment: .leading, spacing: 1) {
                WidgetStreak(moment: moment, size: 28)
                // Kapi's word sits right under the streak, above Kapi's ears, so the two never meet.
                Text(moment.call).font(WidgetLook.display(15)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.8)
                Text(moment.line).font(WidgetLook.text(11.5)).foregroundStyle(ink.opacity(0.85))
                    .lineLimit(4).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 48)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(moment.streak) \(moment.streakLabel). \(moment.call) \(moment.line)")
    }
}

/// The wide widget: the same, with today's goal as a strip of cloth being filled.
struct StreakFaceMedium: View {
    let moment: WidgetMoment
    var hop = 2

    var body: some View {
        let ink = WidgetLook.ink, share = min(1, Double(moment.xp) / Double(max(1, moment.goal)))
        HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                WidgetStreak(moment: moment, size: 36)
                Spacer(minLength: 0)
                Text(moment.call).font(WidgetLook.display(19)).foregroundStyle(ink)
                Text(moment.line).font(WidgetLook.text(13)).foregroundStyle(ink.opacity(0.85)).lineLimit(2).minimumScaleFactor(0.8)
                if moment.mood != .away {
                    HStack(spacing: 8) {
                        GeometryReader { bar in
                            ZStack(alignment: .leading) {
                                Capsule().fill(ink.opacity(0.16))
                                Capsule().fill(WidgetLook.rgb(0x287349)).frame(width: max(8, bar.size.width * share))
                            }
                        }
                        .frame(height: 8)
                        Text("\(moment.xp)/\(moment.goal) XP").font(WidgetLook.text(11, heavy: true)).foregroundStyle(ink.opacity(0.85))
                            .contentTransition(.numericText(value: Double(moment.xp)))
                    }
                    .padding(.top, 3)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            WidgetMascot(moment: moment, hop: hop).frame(width: 96).offset(y: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(moment.streak) \(moment.streakLabel). \(moment.call) \(moment.line) \(moment.xp)/\(moment.goal) XP")
    }
}
