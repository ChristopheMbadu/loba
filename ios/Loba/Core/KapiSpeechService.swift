import Foundation

/// Same first-party learner cookie as sign-in. Modal credentials never ship in the app.
struct KapiSpeechService {
    enum Failure: Error { case login, limit, unavailable, audio, permission, volume, muted, interrupted, noVoice, expiry, topic }
    let origin: URL
    let session: URLSession
    private var endpoint: URL { origin.appendingPathComponent("api/learn/speech").appending(queryItems: [URLQueryItem(name: "mode", value: "call")]) }
    private var liveURL: URL { origin.appendingPathComponent("api/learn/kapi") }

    func liveAvailable() async -> Bool {
        do {
            let req = URLRequest(url: liveURL,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:8)
            let (data, res) = try await session.data(for:req,delegate: NoSpeechRedirect())
            struct Ready: Decodable { let available: Bool }
            guard (res as? HTTPURLResponse)?.statusCode == 200 else { return false }
            return try JSONDecoder().decode(Ready.self,from:data).available
        } catch { return false }
    }

    func generate(_ fields: [String:String], mode: String, step: Int) async throws -> KapiPage {
        var req = URLRequest(url:liveURL,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:55)
        req.httpMethod = "POST"
        req.setValue(origin.absoluteString,forHTTPHeaderField:"Origin")
        req.setValue("application/json",forHTTPHeaderField:"Content-Type")
        req.setValue("no-store",forHTTPHeaderField:"Cache-Control")
        var body: [String:Any] = fields
        body["consent"] = true
        req.httpBody = try JSONSerialization.data(withJSONObject:body)
        do {
            let (data,res) = try await session.data(for:req,delegate: NoSpeechRedirect())
            try Task.checkCancellation()
            switch (res as? HTTPURLResponse)?.statusCode {
            case 401: throw Failure.login
            case 410: throw Failure.expiry
            case 422: throw Failure.topic
            case 429: throw Failure.limit
            case 200:
                guard data.count < 1_650_000 else { throw Failure.unavailable }
                let page = try JSONDecoder().decode(KapiPage.self,from:data)
                guard page.valid(for:mode,step:step) else { throw Failure.unavailable }
                return page
            default: throw Failure.unavailable
            }
        } catch let failure as Failure { throw failure }
          catch { try Task.checkCancellation(); throw Failure.unavailable }
    }

    func available() async -> Bool {
        do {
            var req = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 5)
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, res) = try await session.data(for: req)
            guard (res as? HTTPURLResponse)?.statusCode == 200 else { return false }
            struct Ready: Decodable { let available: Bool }
            return try JSONDecoder().decode(Ready.self, from: data).available
        } catch { return false }
    }

    func transcribe(_ pcm: Data, connecting: Bool = false, live: Bool = false) async throws -> String {
        guard (8000...256000).contains(pcm.count), pcm.count.isMultiple(of: 2) else { throw Failure.audio }
        var req = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: live ? 145 : (connecting ? 100 : 24))
        req.httpMethod = "POST"
        req.setValue(origin.absoluteString, forHTTPHeaderField: "Origin")
        req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        req.httpBody = pcm
        do {
            let (data, res) = try await session.data(for: req, delegate: NoSpeechRedirect())
            try Task.checkCancellation()
            switch (res as? HTTPURLResponse)?.statusCode {
            case 401: throw Failure.login
            case 429: throw Failure.limit
            case 200:
                struct Result: Decodable { let text: String; let provider: String? }
                let result = try JSONDecoder().decode(Result.self, from: data)
                let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard (result.provider == "meta" || text.isEmpty), !connecting || !text.isEmpty else { throw Failure.unavailable }
                return text
            default: throw Failure.unavailable
            }
        } catch let failure as Failure { throw failure }
          catch { try Task.checkCancellation(); throw Failure.unavailable }
    }
}
private final class NoSpeechRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
