import SwiftUI

extension AppStore {
    var academyKey: String {
        PlayCheckpoint.key(owner: learner?.email, language: "ln", activity: "mandombe-v1")
    }
}

enum AcademyMedia {
    static let keys = [
        "kc_mbote","kc_matondo","kc_wapi","kc_awa","kc_kuna","kc_lobi","kc_mbisi",
        "kc_moninga","kc_nasepeli","kc_nalembi","kc_zomi","kc_te",
        "kc_nazali_malamu","kc_ozali_malamu","kc_loba_lisusu","kc_loba_malembe",
        "kc_nayoki_te","kc_nakoya_lobi","kc_tikala_malamu","kc_kende_malamu",
        "kc_nalembi_lelo","kc_nalingi_kosomba_mbisi","kc_tokende_kobina",
        "book_sapatu_01","book_sapatu_03","book_sapatu_05","book_sapatu_06",
        "book_mbula_01","book_mbula_02","book_mbula_03","book_mbula_06"
    ]
}

struct AcademyCard: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct AcademyShare: UIViewControllerRepresentable {
    let image: UIImage
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
