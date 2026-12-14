import CryptoKit
import Foundation
import Observation

struct KapiPage: Codable, Identifiable {
    let lines: [String]
    let translation, tip, hint, word, meaning: String
    let step, total: Int
    let cursor: String?
    let starts: [Double]
    let audio: Data
    var id: Int { step }
    func valid(for mode: String, step expected: Int) -> Bool {
        step == expected && total == (mode == "chat" ? 7 : 5) && step <= total &&
        (step == total ? cursor == nil : cursor?.isEmpty == false) &&
        (1...4).contains(lines.count) && lines.allSatisfy { !$0.isEmpty && $0.count <= 125 } &&
        (starts.isEmpty || starts.count == lines.count && starts.allSatisfy { $0.isFinite && $0 >= 0 } && starts == starts.sorted()) &&
        (90...1_200_000).contains(audio.count)
    }
    func sentence(at seconds: Double) -> Int? {
        starts.lastIndex(where: { $0 <= seconds })
    }
}

struct KapiBook: Codable {
    let mode, topic, level: String
    let pages: [KapiPage]
    var valid: Bool {
        ["story","listen"].contains(mode) && (1...5).contains(pages.count) &&
        pages.enumerated().allSatisfy { $0.element.valid(for: mode,step: $0.offset+1) }
    }
    static func file(_ email: String) -> URL {
        let key = SHA256.hash(data: Data(email.lowercased().utf8)).map { String(format:"%02x",$0) }.joined()
        return URL.applicationSupportDirectory.appendingPathComponent("Kapi-\(key).json")
    }
    static func load(_ file: URL) -> KapiBook? {
        guard let data = try? Data(contentsOf:file), data.count <= 9_000_000,
              let book = try? JSONDecoder().decode(Self.self,from:data), book.valid else { return nil }
        return book
    }
    func write(_ url: URL) throws {
        try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
        try JSONEncoder().encode(self).write(to:url,options:[.atomic,.completeFileProtection])
        var target = url, attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try target.setResourceValues(attributes)
    }
}

@MainActor @Observable final class KapiLive {
    var mode = "chat"
    var topic = "kinshasa"
    var difficulty = "starter"
    var idea = ""
    var review = ""
    var pages = [KapiPage]()
    var saved: KapiBook?
    var saveError = false
    var pending: String?
    var playing: KapiPage?
    var sentence: Int?
    var translated = false
    var isReplay = false
    var allowed = false
    let file: URL?
    var current: KapiPage? { playing ?? pages.last }
    var usesMic: Bool { mode != "listen" && !isReplay }
    init(email: String?) {
        file = email.map(KapiBook.file)
        saved = file.flatMap(KapiBook.load)
    }
    func save() {
        guard let file else { return }
        let book = KapiBook(mode:mode,topic:topic,level:difficulty,pages:pages)
        guard book.valid else { return }
        do { try book.write(file); saved = book; saveError = false } catch { saveError = true }
    }
    func remove() {
        guard let file else { return }
        do { try FileManager.default.removeItem(at:file); saved = nil; saveError = false } catch { saveError = true }
    }
    func restore(_ book: KapiBook) {
        reset()
        mode = book.mode; topic = book.topic; difficulty = book.level; pages = book.pages
    }
    func reset() {
        idea = ""; pending = nil; playing = nil; pages = []; sentence = nil
        saveError = false; isReplay = false; translated = false; review = ""
    }
    func payload(ui: String) -> [String: String] {
        if let cursor = pages.last?.cursor { return ["cursor":cursor,"reply":pending ?? ""] }
        return ["mode":mode,"ui":ui,"topic":topic,"level":difficulty,"idea":idea,"review":review]
    }
}
