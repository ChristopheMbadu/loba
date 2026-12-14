// Run from ios/ with swiftc -O Loba/Core/Kapi{Acoustics,Dialogue,Live,SpeechService}.swift Tests/KapiCallTests.swift -o /tmp/kapi-tests && /tmp/kapi-tests
import Foundation

private final class CallFixture: URLProtocol {
    static var status = 200
    static var uploads = 0
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        precondition(request.url?.absoluteString == "https://example.invalid/api/learn/speech?mode=call")
        var data = #"{"available":true}"#
        if request.httpMethod == "POST" {
            Self.uploads += 1
            precondition(request.value(forHTTPHeaderField: "Origin") == "https://example.invalid")
            precondition(request.value(forHTTPHeaderField: "Content-Type") == "application/octet-stream")
            precondition(request.httpBodyStream != nil || request.httpBody != nil)
            data = #"{"text":"  Na zali malamu!  ","provider":"meta","ms":290}"#
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: Self.status, httpVersion: "HTTP/1.1", headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(data.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main struct KapiCallTests {
    static func main() async throws {
        let root = URL(fileURLWithPath: "Loba/Resources/KapiCalls/")
        let lines = try JSONDecoder().decode([String:[String]].self, from: Data(contentsOf: root.appendingPathComponent("kc_lines.json")))
        let bank = try JSONDecoder().decode([String:KapiAcoustics.Features].self, from: Data(contentsOf: root.appendingPathComponent("kc_patterns.json")))
        var clips = [String:[Int16]]()
        for name in lines.keys {
            let wav = try Data(contentsOf: root.appendingPathComponent("kc_"+name+".wav"))
            precondition(wav.count > 6000 && String(decoding:wav[0..<4],as:UTF8.self) == "RIFF")
            let samples = wav.dropFirst(44).withUnsafeBytes { Array($0.bindMemory(to:Int16.self)) }
            let audio = stride(from:0,to:samples.count-1,by:2).map { samples[$0] }
            precondition(audio.max()! > 2000)
            clips[name] = audio
        }
        var states = [KapiDialogue.Step:KapiDialogue]()
        func check(_ d: KapiDialogue) {
            for clip in d.vocabulary + d.line.audio { precondition(clips[clip] != nil && lines[clip]?.count == 3, clip) }
            states[d.step] = d
        }
        func run(_ scenario: KapiDialogue.Scene, _ input: [String], _ expected: [KapiDialogue.Step]) {
            var d = KapiDialogue(scenario)
            check(d)
            for (text,step) in zip(input,expected) {
                precondition(d.reply(text) == .advanced && d.step == step, "Route failed for " + text)
                check(d)
            }
            precondition(d.history.count == input.count && input.count == expected.count)
        }
        run(.dancing,["Mbote, nazali malámu!","Ɛɛ","Awa","Tikala malamu!"],[.invite,.whereTo,.farewell,.done])
        run(.dancing,["Nazali malamu te","Te","Matondo"],[.tomorrow,.farewell,.done])
        run(.dancing,["Na lɛmbi lelo","Nakoya lobi","Kuna","Kende malamu"],[.tomorrow,.whereTo,.farewell,.done])
        run(.dancing,["Nasepeli","Te","Ee","Awa","Matondo"],[.invite,.tomorrow,.whereTo,.farewell,.done])
        run(.market,["Nalingi kosomba mbisi","Ntalo makasi!","Ee, matondo","Tikala malamu"],[.price,.bargain,.farewell,.done])
        run(.market,["Pondu","Kitisa ntalo","Te","Kende malamu"],[.price,.bargain,.farewell,.done])
        run(.market,["Nyama","Matondo","Tikala malamu"],[.price,.farewell,.done])
        // Verbatim returns from the private Meta 7B v2 worker, December 10.
        run(.market,["pondu","kitisa ntalo","eye","tika la malamu"],[.price,.bargain,.farewell,.done])
        run(.dancing,["nazali malamu","tey","tey","tika la malamu"],[.invite,.tomorrow,.farewell,.done])
        var d = KapiDialogue(.market)
        for bad in ["", "   ", "mpisi", "mbisi te", "mbisi, nyama","kitisa ntalo","hello","mbisiko","eye","tey","tika la malamu"] {
            precondition(d.reply(bad) == .unclear && d.step == .food)
        }
        precondition(d.reply("Lobá malɛmbɛ") == .slowDown)
        precondition(d.reply("Loba lisusu") == .repeatLine && d.history.isEmpty)
        precondition(d.reply("Nalingi kolia mbisi") == .advanced && d.line.audio.first == "mbisi")
        precondition(d.reply("Nayoki te") == .repeatLine && d.step == .price)
        print("Passed 9 dialogue routes, ambiguity, negation, replay, slow speech and clip integrity across",states.count,"states")
        let finalRows = d.history
        d = KapiDialogue(.market)
        precondition(d.history.isEmpty && finalRows.first?.heard == "Nalingi kolia mbisi")
        precondition(d.reply("Pondu") == .advanced && finalRows.first?.id != d.history.first?.id)
        var meter = KapiEndpoint()
        for i in 0..<50 { precondition(!meter.update(db: -65, seconds:Double(i)*0.04)) }
        precondition(!meter.hasVoice)
        for i in 50..<55 { precondition(!meter.update(db: -22, seconds:Double(i)*0.04)) }
        precondition(meter.hasVoice && !meter.update(db:-65,seconds:2.65))
        precondition(meter.update(db:-65,seconds:3.04))
        precondition(KapiAcoustics.features([Int16](repeating:0,count:32000)).isEmpty)
        var total=0, matched=0, negatives=0, falseAccepts=0, wrong=0
        for (step,state) in states where step != .done {
            for (name,clip) in clips {
                let valid = state.vocabulary.contains(name)
                let speeds = valid ? [0.91,1.0,1.09] : [1.0]
                for speed in speeds {
                    var audio = [Int16](repeating:0,count:2000)
                    for i in 0..<Int(Double(clip.count)/speed) {
                        let sample = Int(clip[Int(Double(i)*speed)])
                        audio.append(Int16(sample/2 + ((i*323)%101)-50))
                    }
                    audio += [Int16](repeating:0,count:12000)
                    let match = KapiAcoustics.match(KapiAcoustics.features(audio),options:state.vocabulary,bank:bank)
                    if valid {
                        total += 1
                        if match == name { matched += 1 }
                        else if match != nil { wrong += 1; print("mismatch",step,name,speed,match!) }
                        else if speed == 1 { print("rejected",step,name) }
                    } else {
                        negatives += 1
                        if let match { falseAccepts += 1; print("false acceptance",step,name,match) }
                    }
                }
            }
        }
        print("Course audio under padding, speed, noise and gain changes:",matched,"of",total,"matched,",wrong,"wrong,",total-matched-wrong,"retries")
        print("Out-of-turn course examples:",negatives-falseAccepts,"of",negatives,"rejected")
        precondition(wrong == 0 && matched*100/total >= 90 && falseAccepts == 0)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [CallFixture.self]
        let service = KapiSpeechService(origin: URL(string:"https://example.invalid")!,session: URLSession(configuration:config))
        let ready = await service.available()
        precondition(ready)
        let audio = clips["nazali_malamu"]!.withUnsafeBytes { Data($0) }
        var test = KapiDialogue(.dancing)
        let text = try await service.transcribe(audio)
        precondition(test.reply(text) == .advanced && test.step == .invite && test.history.last?.heard == "Na zali malamu!")
        for (status,expected) in [(401,KapiSpeechService.Failure.login),(429,.limit),(503,.unavailable)] {
            CallFixture.status = status
            do { _ = try await service.transcribe(audio); fatalError("Failed to reject invalid response") }
            catch let e as KapiSpeechService.Failure { precondition(e == expected) }
        }
        for n in [0,7998,8011,256002] {
            do { _ = try await service.transcribe(Data(count:n)); fatalError("Invalid PCM accepted") }
            catch let error as KapiSpeechService.Failure { precondition(error == .audio) }
        }
        precondition(CallFixture.uploads == 4)
        print("Passed endpointing and mocked learner API contract, transcript to next audio, 401, 429, 503, PCM size and alignment")
    }
}
