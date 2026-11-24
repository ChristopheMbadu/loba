import SwiftUI

/// Reads the path strings used by the website's SVG artwork (M L H V Q C S Z, absolute and relative).
enum SVGPath {
    static func parse(_ d: String) -> Path {
        var path = Path()
        var numbers: [CGFloat] = []
        var command: Character = "M"
        var current = CGPoint.zero, start = CGPoint.zero, lastControl: CGPoint?
        var token = ""
        var tokens: [String] = []
        func flushToken() { if !token.isEmpty { tokens.append(token); token = "" } }
        for ch in d {
            if ch.isLetter && ch != "e" { flushToken(); tokens.append(String(ch)) }
            else if ch == "-" { if !token.isEmpty && token.last != "e" { flushToken() }; token.append(ch) }
            else if ch == "." { if token.contains(".") { flushToken() }; token.append(ch) }
            else if ch == "," || ch.isWhitespace { flushToken() }
            else { token.append(ch) }
        }
        flushToken()

        func run() {
            let rel = command.isLowercase
            func pt(_ i: Int) -> CGPoint { CGPoint(x: numbers[i] + (rel ? current.x : 0), y: numbers[i + 1] + (rel ? current.y : 0)) }
            switch command.lowercased() {
            case "m" where numbers.count >= 2:
                current = pt(0); start = current; path.move(to: current); lastControl = nil
                numbers.removeFirst(2); command = rel ? "l" : "L"
            case "l" where numbers.count >= 2:
                current = pt(0); path.addLine(to: current); lastControl = nil; numbers.removeFirst(2)
            case "h" where numbers.count >= 1:
                current.x = numbers[0] + (rel ? current.x : 0); path.addLine(to: current); lastControl = nil; numbers.removeFirst(1)
            case "v" where numbers.count >= 1:
                current.y = numbers[0] + (rel ? current.y : 0); path.addLine(to: current); lastControl = nil; numbers.removeFirst(1)
            case "q" where numbers.count >= 4:
                let c = pt(0), end = pt(2)
                path.addQuadCurve(to: end, control: c); current = end; lastControl = nil; numbers.removeFirst(4)
            case "c" where numbers.count >= 6:
                let c1 = pt(0), c2 = pt(2), end = pt(4)
                path.addCurve(to: end, control1: c1, control2: c2); current = end; lastControl = c2; numbers.removeFirst(6)
            case "s" where numbers.count >= 4:
                let c1 = lastControl.map { CGPoint(x: 2 * current.x - $0.x, y: 2 * current.y - $0.y) } ?? current
                let c2 = pt(0), end = pt(2)
                path.addCurve(to: end, control1: c1, control2: c2); current = end; lastControl = c2; numbers.removeFirst(4)
            default: break
            }
        }

        for item in tokens {
            if let first = item.first, first.isLetter, item.count == 1 {
                command = first
                numbers = []
                if first == "z" || first == "Z" { path.closeSubpath(); current = start; lastControl = nil }
            } else if let value = Double(item) {
                numbers.append(CGFloat(value))
                let need = ["m": 2, "l": 2, "h": 1, "v": 1, "q": 4, "c": 6, "s": 4][command.lowercased()] ?? 99
                if numbers.count >= need { run() }
            }
        }
        return path
    }
}
