import Foundation

private final class LiveEndpoint: URLProtocol {
    static var status = 200
    static var posts = 0
    static var step = 1
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request:URLRequest) -> URLRequest { request }
    override func startLoading() {
        precondition(request.url?.absoluteString == "https://example.invalid/api/learn/kapi")
        precondition(request.value(forHTTPHeaderField:"Authorization") == nil)
        var data = Data(#"{"available":true}"#.utf8)
        if request.httpMethod == "POST" {
            Self.posts += 1
            precondition(request.value(forHTTPHeaderField:"Origin") == "https://example.invalid")
            precondition(request.value(forHTTPHeaderField:"Content-Type") == "application/json")
            precondition(request.value(forHTTPHeaderField:"Cache-Control") == "no-store")
            var body = request.httpBody ?? Data()
            if let stream = request.httpBodyStream {
                stream.open(); defer { stream.close() }
                var block = [UInt8](repeating:0,count:1024)
                while true {
                    let n = stream.read(&block,maxLength:1024)
                    if n <= 0 { break }
                    body.append(contentsOf:block.prefix(n))
                }
            }
            let input = try! JSONSerialization.jsonObject(with:body) as! [String:Any]
            precondition(input["consent"] as? Bool == true)
            if Self.step == 2 {
                precondition(input["reply"] as? String == "Nabosani mbongo na ndako")
                precondition(input["cursor"] as? String == "opaque")
                precondition(input["idea"] == nil)
            }
            let result:[String:Any] = ["lines":["Sango nini?"],"starts":[0.0],"audio":Data(repeating:5,count:450).base64EncodedString(),
              "step":Self.step,"total":5,"word":"sango","meaning":"news","translation":"What's new?","hint":"Malamu","tip":"","cursor":"opaque"]
            data = try! JSONSerialization.data(withJSONObject:result)
        }
        let res = HTTPURLResponse(url:request.url!,statusCode:Self.status,httpVersion:"HTTP/1.1",headerFields:nil)!
        client?.urlProtocol(self,didReceive:res,cacheStoragePolicy:.notAllowed)
        client?.urlProtocol(self,didLoad:data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main struct KapiLiveServiceTests {
    @MainActor static func main() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [LiveEndpoint.self]
        let api = KapiSpeechService(origin:URL(string:"https://example.invalid")!,session:URLSession(configuration:config))
        let enabled = await api.liveAvailable()
        precondition(enabled)
        let session = KapiLive(email:nil)
        session.mode = "story"; session.idea = "zando"
        let first = try await api.generate(session.payload(ui:"en"),mode:"story",step:1)
        session.pages.append(first)
        session.pending = "Nabosani mbongo na ndako"
        LiveEndpoint.step = 2
        let page = try await api.generate(session.payload(ui:"en"),mode:"story",step:2)
        precondition(page.audio.count == 450 && page.starts == [0.0])
        for (code,expected) in [(401,KapiSpeechService.Failure.login),(410,.expiry),(422,.topic),(429,.limit),(503,.unavailable),(200,.unavailable)] {
            LiveEndpoint.status = code
            do {
                _ = try await api.generate(session.payload(ui:"en"),mode:"story",step:3)
                fatalError("Incorrect page accepted")
            } catch let error as KapiSpeechService.Failure { precondition(error == expected) }
        }
        precondition(LiveEndpoint.posts == 8)
        print("Live request consent, transcript, cursor, audio, ordering and failure checks passed")
    }
}
