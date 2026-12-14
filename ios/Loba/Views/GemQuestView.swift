import CryptoKit
import SwiftUI
import UIKit
import WebKit

@MainActor private func gemQuestProfile(_ store: AppStore) -> String {
    guard let email = store.learner?.email else { return "guest" }
    return SHA256.hash(data: Data(email.lowercased().utf8)).map { String(format: "%02x", $0) }.joined()
}

extension GemQuestSession {
    @MainActor init(store: AppStore) {
        self.init(profile: gemQuestProfile(store), state: store.state, language: store.language,
                  units: store.units, muted: BackgroundMusic.shared.mutedAll)
    }
}

struct GemQuestScreen: View {
    let session: GemQuestSession
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ready = false
    @State private var failed = false

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.19, blue: 0.26).ignoresSafeArea()
            if failed {
                VStack(spacing: 24) {
                    Text(L("Impossible de charger Gem Quest.", "Gem Quest couldn’t load."))
                        .foregroundStyle(.white)
                    Button(L("Retour à la pratique", "Back to Practice")) { dismiss() }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                GemQuestBoard(session: session, reduceMotion: reduceMotion, onEvent: receive)
                    // The game uses viewport-fit=cover and safe-area-inset-* for its controls.
                    .ignoresSafeArea()
                    .opacity(ready ? 1 : 0).allowsHitTesting(ready)
                if !ready {
                    ProgressView("Gem Quest").tint(.white).foregroundStyle(.white)
                }
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(12))
            if !Task.isCancelled && !ready { failed = true }
        }
        .preferredColorScheme(.dark)
        .onDisappear { Voice.stop() }
        .accessibilityAction(.escape) { dismiss() }
        .onChange(of: store.state.lang) { _, code in if code != session.code { dismiss() } }
        .onChange(of: store.learner?.email) { _, _ in dismiss() }
    }

    private func receive(_ event: [String: Any], webView: WKWebView?) {
        guard let type = event["type"] as? String else { return }
        if type == "error" { failed = true; return }
        guard store.state.lang == session.code, session.profile == gemQuestProfile(store),
              event["code"] as? String == session.code else { dismiss(); return }
        switch type {
        case "ready": ready = true
        case "save":
            if let state = event["state"] as? [String: Any] { session.save(state) }
        case "word", "listen":
            if let index = event["id"] as? Int, session.words.indices.contains(index),
               event["audible"] as? Bool == true, session.words[index].audio != nil {
                guard let token = event["token"] as? Int else { return }
                Voice.say(session.words[index], automatic: type == "word") { [weak webView] heard in
                    webView?.evaluateJavaScript("window.GemQuestVoiceDone?.(\(token),\(heard))")
                }
            }
        case "stop": Voice.stop()
        case "complete": store.leagueEvent("gems")
        case "review":
            if let answer = session.review(event) { store.recordWord(answer.term, correct: answer.correct) }
        case "close": dismiss()
        default: break
        }
    }
}

/// Only the local game runs here. No network, website sign-in or shared cookies.
private struct GemQuestBoard: UIViewRepresentable {
    let session: GemQuestSession
    let reduceMotion: Bool
    let onEvent: ([String: Any], WKWebView?) -> Void

    @MainActor final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let light = UIImpactFeedbackGenerator(style: .light)
        private let medium = UIImpactFeedbackGenerator(style: .medium)
        private let heavy = UIImpactFeedbackGenerator(style: .heavy)
        private let success = UINotificationFeedbackGenerator()
        private var activePulse = 0
        private var active = true

        func stop() { active = false; activePulse += 1; receive = { _, _ in } }

        func feedback(_ cue: String) {
            guard UIApplication.shared.applicationState == .active else { return }
            activePulse += 1
            let pulse = activePulse
            let first = (cue == "power" || cue == "blast") ? heavy : (cue == "combo" ? medium : light)
            if cue == "finish" {
                success.notificationOccurred(.success)
                return
            }
            first.impactOccurred(intensity: cue == "select" ? 0.44 : 1)
            if cue == "blast" || cue == "power" || cue == "combo" {
                let echo = cue == "blast" ? medium : light
                echo.prepare()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.084) { [weak self] in
                    guard let self = self, self.activePulse == pulse,
                          UIApplication.shared.applicationState == .active else { return }
                    echo.impactOccurred(intensity: 0.72)
                }
            }
        }

        var receive: ([String: Any], WKWebView?) -> Void
        init(receive: @escaping ([String: Any], WKWebView?) -> Void) { self.receive = receive }

        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard active, message.frameInfo.isMainFrame,
                  let event = message.body as? [String: Any],
                  event["game"] as? String == "gem-quest" else { return }
            if event["type"] as? String == "haptic", let cue = event["cue"] as? String {
                feedback(cue)
                return
            }
            receive(event, message.webView)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            receive(["type": "error"], webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            receive(["type": "error"], webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            receive(["type": "error"], webView)
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
            action.request.url?.absoluteString == "about:blank" && action.targetFrame?.isMainFrame == true
                ? .allow : .cancel
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(receive: onEvent) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(context.coordinator, name: "gemQuest")
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.bounces = false
        view.scrollView.isScrollEnabled = false
        view.navigationDelegate = context.coordinator
        do {
            guard let url = Bundle.main.url(forResource: "GemQuest", withExtension: "html")
            else { throw CocoaError(.fileNoSuchFile) }
            let template = try String(contentsOf: url, encoding: .utf8)
            let html = try session.page(template: template, reduceMotion: reduceMotion)
            view.loadHTMLString(html, baseURL: nil)
        } catch {
            let handler = onEvent
            DispatchQueue.main.async { handler(["type": "error"], nil) }
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.receive = onEvent
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        coordinator.stop()
        view.configuration.userContentController.removeScriptMessageHandler(forName: "gemQuest")
        view.navigationDelegate = nil
        view.stopLoading()
    }
}
