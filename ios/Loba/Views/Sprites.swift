import SwiftUI
import ImageIO

/// One of the animations drawn for the app: its frames in a grid, four across, in a WebP in `Resources/Mascots`.
/// `tools/build-mascot-sprites.py` makes the sheets from the artwork and prints these tables.
/// Android carries the same ones in `Sprites.kt`.
struct Clip: Equatable {
    let sheet: String
    var cells = 8
    var order = Array(0..<8)
    /// How long each step of `order` is held, in milliseconds.
    let ms: [Int]
    /// The cell to rest on when motion is off.
    var rest = 0

    var length: Double { Double(ms.reduce(0, +)) / 1000 }

    /// The cell to show `time` seconds in. With a `pause`, the character stands on the first cell between rounds.
    func cell(at time: Double, pause: Double = 0) -> Int {
        var left = time.truncatingRemainder(dividingBy: length + pause) * 1000
        for (step, held) in ms.enumerated() {
            if left < Double(held) { return order[step] }
            left -= Double(held)
        }
        return order[0]
    }

    static let okapiJump = Clip(sheet: "okapi-jump", cells: 9, order: Array(0..<9), ms: [260, 120, 90, 100, 150, 100, 100, 100, 300])
    static let okapiLaugh = Clip(sheet: "okapi-laugh", cells: 9, order: [0, 1, 2, 3, 4, 5, 4, 3, 4, 5, 6, 7, 8], ms: [450, 130, 130, 110, 110, 110, 110, 110, 110, 130, 160, 130, 500])
    static let bonoboWelcome = Clip(sheet: "bonobo-welcome", ms: [200, 110, 120, 120, 120, 120, 110, 200])
    static let bonoboCorrect = Clip(sheet: "bonobo-correct", ms: [200, 100, 120, 100, 120, 100, 160, 220], rest: 3)
    static let bonoboTryAgain = Clip(sheet: "bonobo-try-again", ms: [250, 130, 180, 130, 150, 130, 180, 250])
    static let pangolinThinking = Clip(sheet: "pangolin-thinking", ms: [240, 180, 160, 240, 200, 100, 160, 240])
    static let pangolinHint = Clip(sheet: "pangolin-hint", ms: [240, 140, 140, 180, 160, 140, 180, 240], rest: 4)
    static let elephantCompleted = Clip(sheet: "elephant-completed", ms: [220, 130, 160, 180, 180, 130, 150, 230], rest: 3)
    static let elephantResting = Clip(sheet: "elephant-resting", ms: [240, 180, 180, 240, 180, 180, 180, 240])
}

/// The pictures, read once and kept. Used from views only, so from the main thread only.
enum Sprites {
    private static var sheets: [String: [CGImage]] = [:]
    private static var pictures: [String: CGImage] = [:]

    static func picture(_ name: String) -> CGImage? {
        if let known = pictures[name] { return known }
        guard let url = Bundle.main.url(forResource: name, withExtension: "webp"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        pictures[name] = image
        return image
    }

    static func cells(_ clip: Clip) -> [CGImage] {
        if let known = sheets[clip.sheet] { return known }
        guard let sheet = picture(clip.sheet) else { return [] }
        let side = sheet.width / 4
        let cut = (0..<clip.cells).compactMap { sheet.cropping(to: CGRect(x: ($0 % 4) * side, y: ($0 / 4) * side, width: side, height: side)) }
        sheets[clip.sheet] = cut
        return cut
    }
}

/// Plays a clip, filling a square.
struct SpriteView: View {
    let clip: Clip
    var size: CGFloat = 120
    /// Seconds to stand still between rounds.
    var pause = 0.0
    var speed = 1.0
    /// Hold the first cell and do not play at all.
    var still = false
    @State private var born = Date()

    var body: some View {
        let cells = Sprites.cells(clip)
        TimelineView(ambient(paused: still)) { timeline in
            let cell = still ? 0 : Motion.still ? clip.rest : clip.cell(at: timeline.date.timeIntervalSince(born) * speed, pause: pause)
            if cell < cells.count {
                Image(decorative: cells[cell], scale: 1).resizable().interpolation(.high)
            } else {
                Color.clear
            }
        }
        .frame(width: size, height: size)
        .onChange(of: clip) { born = Date() }
        .accessibilityHidden(true)
    }
}

/// One of the forest friends, standing on the bottom edge of its square: the bonobo cheers answers on,
/// the pangolin thinks and gives hints, the elephant marks what is finished.
struct FriendView: View {
    let clip: Clip
    var size: CGFloat = 120
    var pause = 0.0

    var body: some View {
        SpriteView(clip: clip, size: size * 0.96, pause: pause).frame(width: size, height: size, alignment: .bottom)
    }
}

/// Kapi standing up to greet: the okapi as it appears on the launch screen. It waves, winks now and then,
/// and leaps when it cheers or is tapped.
struct KapiView: View {
    enum Mood { case hello, cheer }
    var mood: Mood = .hello
    var height: CGFloat = 160
    var tappable = true
    @State private var born = Date()
    @State private var leapt: Date?

    /// The pose and how high off the ground, as a share of the height.
    private func pose(_ now: Date) -> (String, CGFloat) {
        if Motion.still { return ("wave", 0) }
        func leap(_ t: Double) -> (String, CGFloat)? {
            if t < 0.22 { return ("crouch", 0) }
            if t < 0.64 { return ("jump", sin((t - 0.22) / 0.42 * .pi) * 0.16) }
            if t < 0.9 { return ("land", 0) }
            return nil
        }
        if let leapt, let pose = leap(now.timeIntervalSince(leapt)) { return pose }
        let t = now.timeIntervalSince(born)
        if mood == .cheer, let pose = leap(t.truncatingRemainder(dividingBy: 2.6)) { return pose }
        let beat = t.truncatingRemainder(dividingBy: 4.6)
        return (beat > 3.8 && beat < 4.2 ? "blink" : "wave", 0)
    }

    var body: some View {
        TimelineView(ambient()) { timeline in
            let (name, lift) = pose(timeline.date)
            if let art = Sprites.picture("kapi-\(name)") {
                Image(decorative: art, scale: 1).resizable().interpolation(.high).offset(y: -lift * height)
            } else {
                Color.clear
            }
        }
        .frame(width: height * 403 / 624, height: height)
        .contentShape(Rectangle())
        .onTapGesture {
            guard tappable else { return }
            Sfx.play(.pop); Haptic.tap()
            leapt = Date()
        }
        .accessibilityHidden(true)
    }
}
