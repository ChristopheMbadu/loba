import Foundation

/// Each phrase has a published Lingala recording. Only the recognizer supplies
/// learner text. The dialogue decides which recordings to play next.
struct KapiDialogue {
    enum Scene: CaseIterable { case dancing, market }
    enum Step { case mood, invite, tomorrow, whereTo, food, price, bargain, farewell, done }
    enum Response: Equatable { case advanced, repeatLine, slowDown, unclear }
    struct Line {
        let audio: [String]
        let ln: String
        let fr: String
        let en: String
        init(_ audio: [String], _ ln: String, _ fr: String, _ en: String) {
            self.audio = audio; self.ln = ln; self.fr = fr; self.en = en
        }
    }
    struct Turn: Identifiable {
        let id = UUID()
        let prompt: Line
        let heard: String
        let answer: String
    }
    let scene: Scene
    private(set) var step: Step
    private(set) var line: Line
    private(set) var history: [Turn] = []
    private(set) var repeats = 0
    private(set) var misses = 0

    init(_ scene: Scene) {
        self.scene = scene
        switch scene {
        case .dancing:
            step = .mood
            line = Line(["mbote","moninga","sango_nini"],"Mbote, moninga! Sango nini?", "Salut, ça va ?", "Hey, friend! How are you?")
        case .market:
            step = .food
            line = Line(["mbote","mbisi","nyama","pondu"],"Mbote! Mbisi, nyama, pondu?", "Bonjour ! Poisson, viande ou feuilles de manioc ?", "Hello! Fish, meat or cassava leaves?")
        }
    }

    /// Keys are also the small set of acoustic templates allowed on this turn.
    var choices: [String] {
        switch step {
        case .mood: return ["nazali_malamu", "nalembi_lelo", "nasepeli", "nalembi", "matondo_nazali_malamu"]
        case .invite: return ["ee","te","lobi","nalembi","nakoya_lobi"]
        case .tomorrow: return ["ee","te","nakoya_lobi"]
        case .whereTo: return ["awa","kuna"]
        case .food: return ["mbisi","nyama","pondu","nalingi_kolia_mbisi","nalingi_kosomba_mbisi"]
        case .price: return ["kitisa_ntalo","matondo","ntalo_makasi","ee","te"]
        case .bargain: return ["ee","te","matondo"]
        case .farewell: return ["tikala_malamu","matondo","kende_malamu"]
        case .done: return []
        }
    }
    static let commands = ["loba_lisusu", "loba_malembe", "nayoki_te"]
    var vocabulary: [String] { choices + Self.commands }
    static func words(_ text: String) -> [String] {
        text.lowercased().replacingOccurrences(of: "ɛ", with: "e").replacingOccurrences(of: "ɔ", with: "o")
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "ln"))
            .split { !$0.isLetter }.map(String.init)
    }

    mutating func reply(_ text: String) -> Response {
        guard step != .done else { return .unclear }
        let w = Self.words(text)
        let tokens = Set(w)
        func any(_ options: String...) -> Bool { !tokens.isDisjoint(with: options) }
        func phrase(_ s: String) -> Bool { (" " + w.joined(separator: " ") + " ").contains(" " + s + " ") }
        if phrase("loba malembe") { repeats += 1; return .slowDown }
        if phrase("loba lisusu") || phrase("nayoki te") || phrase("na yoki te") {
            repeats += 1; return .repeatLine
        }
        // OmniASR produced “eye” and “tey” on the short course recordings.
        // Constrain those variants to direct yes/no replies, never substrings.
        let binary = step == .invite || step == .tomorrow || step == .price || step == .bargain
        let no = any("te","teh") || (binary && (w == ["tey"] || w == ["tey","matondo"]))
        let yes = any("e","ee","eee","eh","iyo","solo","malamu","ok") || phrase("to kende") || any("tokende")
            || (binary && (w == ["eye"] || w == ["eye","matondo"]))
        let tired = any("nalembi") || phrase("na lembi")
        let thanks = any("matondo","melesi","merci")
        let old = line
        var answer: String?
        func tomorrow() -> Line { Line(["lobi"], "Lobi?", "Demain ?", "Tomorrow?") }
        func goodbye(_ happy: Bool) -> Line {
            happy ? Line(["matondo","kende_malamu"],"Matondo! Kende malamu.", "Merci ! Bonne route.", "Thanks! Take care.") :
                Line(["kende_malamu"],"Kende malamu.", "Au revoir !", "Take care!")
        }
        switch step {
        case .mood:
            if tired || phrase("malamu te") || phrase("kitoko te") {
                answer = tired ? "nalembi_lelo" : "malamu te"
                step = .tomorrow
                line = Line(["tokende_kobina","lobi"],"Tokende kobina lobi?", "On va danser demain ?", "Shall we go dancing tomorrow?")
            } else if !no && (any("malamu","malam","kitoko","bien","nasepeli","kimia") || phrase("na sepeli")) {
                answer = any("nasepeli","sepeli") ? "nasepeli" : "nazali_malamu"
                step = .invite
                line = Line(["nasepeli_mingi","tokende_kobina"],"Nasepeli mingi! Tokende kobina!", "Ça me fait plaisir ! Allons danser !", "I’m so glad! Let’s go dancing!")
            } else if w == ["mbote"] {
                line = Line(["ozali_malamu"],"Ozali malamu?", "Tu vas bien ?", "Are you well?")
                repeats += 1
                return .repeatLine
            }
        case .invite, .tomorrow:
            if no && yes && !phrase("malamu te") { break }
            if no || tired {
                answer = tired ? "nalembi" : "te"
                if step == .invite { step = .tomorrow; line = tomorrow() }
                else { step = .farewell; line = goodbye(false) }
            } else if yes || any("lobi","nakoya","nalingi") {
                let meetingTomorrow = step == .tomorrow || any("lobi")
                answer = any("lobi") ? "lobi" : "ee"
                step = .whereTo
                line = meetingTomorrow
                    ? Line(["nakoya_lobi","wapi"],"Nakoya lobi. Wapi?", "Je viendrai demain. Où ?", "I’ll come tomorrow. Where?")
                    : Line(["wapi"],"Wapi?", "Où ?", "Where?")
            }
        case .whereTo:
            let here = any("awa"), there = any("kuna")
            if here != there && !no {
                answer = here ? "awa" : "kuna"
                step = .farewell
                line = Line([here ? "awa" : "kuna", "matondo","kende_malamu"], here ? "Awa! Matondo, kende malamu." : "Kuna! Matondo, kende malamu.",
                            here ? "Ici ! Merci, à bientôt." : "Là-bas ! Merci, à bientôt.", here ? "Here! Thanks, see you." : "Over there! Thanks, see you.")
            }
        case .food:
            let menu = [("mbisi","Mbisi","Le poisson","Fish"),("nyama","Nyama","La viande","Meat"),("pondu","Pondu","Les feuilles de manioc","Cassava leaves")]
            let foods = menu.filter { tokens.contains($0.0) }
            if foods.count == 1, !no, let item = foods.first {
                answer = item.0
                step = .price
                line = Line([item.0,"ntuku_mibale"],"\(item.1), ntuku mibale.", "\(item.2), vingt.", "\(item.3), twenty.")
            }
        case .price, .bargain:
            if step == .price && (any("kitisa","makasi","mingi") || phrase("ki tisa")) && !no {
                answer = any("makasi","mingi") ? "ntalo_makasi" : "kitisa_ntalo"
                step = .bargain
                line = Line(["zomi"],"Zomi?", "Dix ?", "Ten?")
            } else if (no != yes) || (thanks && !no) {
                answer = no ? "te" : thanks ? "matondo" : "ee"
                step = .farewell; line = goodbye(!no)
            }
        case .farewell:
            let farewell = any("tikala","kende","botikala","bokende") || phrase("tika la") || phrase("ke nde")
            if !no && ((farewell && any("malamu","malam")) || thanks) {
                answer = thanks ? "matondo" : any("kende","bokende") ? "kende_malamu" : "tikala_malamu"
                step = .done
                line = Line(["matondo"],"Matondo!", "Merci !", "Thank you!")
            }
        case .done: break
        }
        guard let answer else { misses += 1; return .unclear }
        history.append(Turn(prompt: old, heard: text, answer: answer))
        return .advanced
    }
}
