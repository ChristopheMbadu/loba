// Run from ios/ with swiftc -parse-as-library Loba/Core/KapiLive.swift Tests/KapiLiveTests.swift -o /tmp/kapi-live-tests && /tmp/kapi-live-tests
import Foundation

@main struct KapiLiveTests {
    @MainActor static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:root) }
        let url = root.appendingPathComponent("book.json")
        let live = KapiLive(email:nil)
        let page = KapiPage(lines:["Tokómi na zando.","Osombi nini?"], translation:"At the market. What did you buy?",
          tip:"",hint:"Pondu",word:"zando",meaning:"market",step:1,total:5,cursor:"test-token",
          starts:[0,1.1],audio:Data(repeating:1,count:510))
        precondition(page.valid(for:"story",step:1) && !page.valid(for:"chat",step:1))
        precondition(page.sentence(at:1.09) == 0 && page.sentence(at:1.1) == 1)
        live.mode="listen"
        precondition(!live.usesMic && live.payload(ui:"fr")["mode"] == "listen")
        live.mode="story"
        live.idea="mon histoire"
        live.pages=[page]; live.pending="Nabosani mbongo na ndako"
        precondition(live.usesMic && live.payload(ui:"fr")["reply"] == live.pending)
        precondition(live.payload(ui:"fr")["cursor"] == "test-token")
        let book = KapiBook(mode:live.mode,topic:live.topic,level:live.difficulty,pages:live.pages)
        let encoded = String(decoding:try JSONEncoder().encode(book),as:UTF8.self)
        precondition(!encoded.contains("Nabosani") && !encoded.contains("mon histoire"))
        try book.write(url)
        let saved = KapiBook.load(url)!
        live.reset()
        live.restore(saved); live.isReplay=true
        precondition(!live.usesMic && live.pages.count == 1 && live.pending == nil)
        precondition(live.pages[0].audio == page.audio)
        precondition(KapiBook.file("A@example.org") != KapiBook.file("B@example.org"))
        print("Kapi Live bookmark, replay and microphone checks passed")
    }
}
