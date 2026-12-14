import AVFoundation
import SwiftUI

private struct KidsBook: Decodable, Identifiable {
    struct Page: Decodable {
        let ln, en, fr, art: String
    }
    let id, title: String
    let pages: [Page]
    let audioPath: String?

    static let shelf: [Self] = {
        guard let url = Bundle.main.url(forResource: "kids-books", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Self].self, from: data)) ?? []
    }()
}

struct KidsBooksView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var book: KidsBook?
    @State private var shelf = KidsBook.shelf
    @State private var index = 0
    @State private var translated = false
    @StateObject private var narration = BookNarration()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let book {
                VStack(spacing: 8) {
                    HStack {
                        Button { closeBook() } label: { Label(L("Livres", "Books"), systemImage: "chevron.left") }
                        Spacer()
                        if let path = book.audioPath, path.hasPrefix("/api/v1/stories/") {
                            Button {
                                if narration.isPlaying { narration.stop() }
                                else { narration.play(API.url(path)) }
                            } label: {
                                Image(systemName: narration.isPlaying ? "stop.fill" : "speaker.wave.2.fill")
                                    .frame(width: 44, height: 44)
                            }.accessibilityLabel(narration.isPlaying ? L("Arrêter", "Stop narration") : L("Écouter le livre", "Listen to the book"))
                        }
                        Button { translated.toggle() } label: { Image(systemName: "character.book.closed").frame(width: 44, height: 44) }
                            .accessibilityLabel(L("Traduction", "Translation"))
                            .accessibilityValue(translated ? L("Activée", "On") : L("Désactivée", "Off"))
                    }
                    Text(book.title).font(.system(.headline, design: .serif))
                    CurlReader(index: $index, count: book.pages.count, reduceMotion: reduceMotion) { i in
                        let page = book.pages[i]
                        GeometryReader { geometry in
                            ScrollView {
                                VStack(alignment: .leading, spacing: 14) {
                                    if !page.art.isEmpty {
                                        BookPicture(name: page.art).frame(maxWidth: .infinity)
                                            .frame(height: max(140, min(345, geometry.size.height * 0.53)))
                                    }
                                    Text(page.ln).font(.system(.title2, design: .serif)).fixedSize(horizontal: false, vertical: true)
                                    if translated && !L(page.fr,page.en).isEmpty { Text(L(page.fr, page.en)).font(.body).foregroundStyle(.secondary) }
                                    Text("—  \(i + 1)  —").font(.system(.footnote, design: .serif)).frame(maxWidth: .infinity)
                                }.padding(24)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background {
                                if let paper = Self.paper { Image(uiImage: paper).resizable(resizingMode: .tile) }
                            }
                            .overlay(alignment: .leading) {
                                LinearGradient(colors: [.brown.opacity(0.18), .clear], startPoint: .leading, endPoint: .trailing)
                                    .frame(width: 19).allowsHitTesting(false)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                            .shadow(color: .brown.opacity(0.28), radius: 1, x: 1, y: 3)
                        }.padding(.horizontal, 5).padding(.bottom, 7)
                    }
                    .id("\(book.id)-\(translated)-\(reduceMotion)")
                    HStack {
                        Button(L("Retour", "Back")) { turn(index - 1) }.disabled(index == 0)
                        Spacer()
                        Text("\(index + 1) / \(book.pages.count)").monospacedDigit()
                        Spacer()
                        Button(index + 1 < book.pages.count ? L("Suite", "Next") : L("Fin", "Finish")) {
                            if index + 1 < book.pages.count { turn(index + 1) } else { AppStore.shared.leagueEvent("book"); closeBook() }
                        }
                    }.buttonStyle(.bordered).controlSize(.large)
                }.padding(.horizontal, 12).frame(maxWidth: 680)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Button(L("Fermer", "Close")) { dismiss() }.frame(minHeight: 44)
                        GameIntro(art:"books",title:L("Livres illustrés","Storybooks"),detail:L("Lis et écoute en lingala.","Read and listen in Lingala."),tone:.peach)
                        ForEach(shelf) { item in
                            Button { book = item } label: {
                                HStack {
                                    BookPicture(name: item.pages.first?.art ?? "").frame(width: 68, height: 68)
                                    Text(item.title)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }.font(.display(21)).foregroundStyle(Color.ink).multilineTextAlignment(.leading).padding(12).gameTile(.ivory)
                            }.buttonStyle(PracticePress())
                        }
                    }.frame(maxWidth: 620).padding(24)
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.paper).onDisappear { narration.stop() }
        .task {
            let cache = UserDefaults.standard
            let decoder = JSONDecoder()
            if let data = cache.data(forKey: "story-shelf"), let books = try? decoder.decode([KidsBook].self, from: data) { shelf = books }
            guard let (data,response) = try? await URLSession.shared.data(from: API.url("/api/v1/stories")),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let books = try? decoder.decode([KidsBook].self, from: data), books.allSatisfy({ !$0.pages.isEmpty }), !Task.isCancelled else { return }
            shelf = books
            cache.set(data, forKey: "story-shelf")
        }
    }

    private static let paper = Bundle.main.url(forResource: "book-paper", withExtension: "jpg")
        .flatMap { UIImage(contentsOfFile: $0.path) }

    private func turn(_ page: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) { index = page }
    }

    private func closeBook() { narration.stop(); book = nil; index = 0; translated = false }
}

/// UIKit renders the paper mesh, its reverse face and its moving shadow.
private struct CurlReader<Content: View>: UIViewControllerRepresentable {
    @Binding var index: Int
    let count: Int
    let reduceMotion: Bool
    @ViewBuilder let page: (Int) -> Content

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let controller = UIPageViewController(transitionStyle: reduceMotion ? .scroll : .pageCurl,
                                              navigationOrientation: .horizontal)
        controller.dataSource = context.coordinator
        controller.delegate = context.coordinator
        controller.setViewControllers([context.coordinator.leaf(index)], direction: .forward, animated: false)
        return controller
    }

    func updateUIViewController(_ controller: UIPageViewController, context: Context) {
        context.coordinator.reader = self
        context.coordinator.sync(controller)
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var reader: CurlReader
        private var turning = false

        init(_ reader: CurlReader) { self.reader = reader }

        func leaf(_ number: Int) -> UIViewController {
            let host = UIHostingController(rootView: reader.page(number))
            host.view.tag = number
            host.view.backgroundColor = UIColor(Color.paper)
            return host
        }

        func sync(_ controller: UIPageViewController) {
            guard !turning, let current = controller.viewControllers?.first?.view.tag,
                  current != reader.index else { return }
            turning = true
            controller.setViewControllers([leaf(reader.index)], direction: reader.index > current ? .forward : .reverse,
                                          animated: !reader.reduceMotion) { [weak self, weak controller] _ in
                guard let self, let controller else { return }
                self.turning = false
                self.sync(controller)
            }
        }

        func pageViewController(_ controller: UIPageViewController, viewControllerBefore current: UIViewController) -> UIViewController? {
            let number = current.view.tag - 1
            return number >= 0 ? leaf(number) : nil
        }

        func pageViewController(_ controller: UIPageViewController, viewControllerAfter current: UIViewController) -> UIViewController? {
            let number = current.view.tag + 1
            return number < reader.count ? leaf(number) : nil
        }

        func pageViewController(_ controller: UIPageViewController, willTransitionTo pending: [UIViewController]) {
            turning = true
        }

        func pageViewController(_ controller: UIPageViewController, didFinishAnimating finished: Bool,
                                previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
            turning = false
            if completed, let visible = controller.viewControllers?.first { reader.index = visible.view.tag }
        }
    }
}

private struct BookPicture: View {
    let name: String
    var body: some View {
        if let url = Bundle.main.url(forResource: name, withExtension: "jpg"),
           let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 12)).accessibilityHidden(true)
        }
    }
}

@MainActor
private final class BookNarration: NSObject, ObservableObject, @preconcurrency AVAudioPlayerDelegate {
    @Published private(set) var isPlaying = false
    private var player: AVAudioPlayer?
    private var download: Task<Void, Never>?

    func play(_ url: URL) {
        stop()
        isPlaying = true
        download = Task {
            let response = try? await URLSession.shared.data(from: url)
            guard !Task.isCancelled else { return }
            guard let (data,http) = response, (http as? HTTPURLResponse)?.statusCode == 200,
                  let audio = try? AVAudioPlayer(data: data) else { stop(); return }
            player = audio
            audio.delegate = self
            isPlaying = audio.play()
            BackgroundMusic.shared.voice(isPlaying)
        }
    }

    func stop() {
        download?.cancel()
        download = nil
        player?.stop()
        player = nil
        isPlaying = false
        BackgroundMusic.shared.voice(false)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if self.player === player { stop() }
    }
}
