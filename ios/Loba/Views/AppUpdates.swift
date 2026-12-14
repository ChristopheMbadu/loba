import SwiftUI
import UserNotifications

final class UpdateDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken token: Data) {
        let hex = token.map { String(format:"%02x",$0) }.joined()
        Task { @MainActor in await AppUpdates.shared.register(hex) }
    }
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        AppUpdates.shared.failed = true
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                             withCompletionHandler completion: @escaping () -> Void) {
        if let target = response.notification.request.content.userInfo["iosUpdate"] as? String {
            Task { @MainActor in
                if AppUpdates.newer(target) { UIApplication.shared.open(AppUpdates.link) }
            }
        }
        completion()
    }
}

@MainActor @Observable final class AppUpdates {
    static let shared = AppUpdates()
    static let link = URL(string:"https://apps.apple.com/app/id6836552772")!
    static let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0"
    static let build = Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? "0"
    static func newer(_ v:String) -> Bool {
        func parts(_ input:String) -> [Int] {
            Array((input.split(separator:".").compactMap { Int($0) } + [0,0,0]).prefix(3))
        }
        return parts(version).lexicographicallyPrecedes(parts(v))
    }
    private let defaults = UserDefaults.standard
    private var installation:String {
        if let saved = defaults.string(forKey:"updates.install") { return saved }
        let key = UUID().uuidString
        defaults.set(key,forKey:"updates.install")
        return key
    }
    var enabled = UserDefaults.standard.bool(forKey:"updates.optIn")
    var failed = false
    var denied = false
    var checking = false
    var latest:String?
    var dismissed = UserDefaults.standard.string(forKey:"updates.hidden")
    private var lastCheck = Date.distantPast
    private var writing = false
    private var queued:String?
    func check(force:Bool = false) async {
        guard !checking, force || Date().timeIntervalSince(lastCheck)>14400 else { return }
        checking = true
        defer { checking = false }
        do {
            let (data,response) = try await URLSession.shared.data(from:API.url("/api/ios/release"))
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let v = try JSONDecoder().decode([String:String].self,from:data)["version"] else {
                latest = nil
                return
            }
            latest = v
            lastCheck = Date()
        } catch { if !Task.isCancelled { latest = nil } }
    }
    func refresh() async {
        if enabled {
            let permission = await UNUserNotificationCenter.current().notificationSettings()
            if permission.authorizationStatus == .denied { denied = true; await set(false) }
            else if enabled { UIApplication.shared.registerForRemoteNotifications() }
        } else if defaults.bool(forKey:"updates.remove") { await register("") }
        await check()
    }
    func set(_ on:Bool) async {
        failed = false
        if on {
            do {
                guard try await UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound]) else {
                    denied = true
                    return
                }
            } catch { failed = true; return }
            denied = false
        }
        enabled = on
        defaults.set(on,forKey:"updates.optIn")
        defaults.set(!on,forKey:"updates.remove")
        if on { UIApplication.shared.registerForRemoteNotifications() }
        else { UIApplication.shared.unregisterForRemoteNotifications(); await register("") }
    }
    func register(_ token:String) async {
        guard enabled == !token.isEmpty else { return }
        queued = token
        guard !writing else { return }
        writing = true
        defer { writing = false }
        while let current = queued {
            queued = nil
            var request = URLRequest(url:API.url("/api/ios/device"),timeoutInterval:12)
            request.httpMethod = "POST"
            request.httpShouldHandleCookies = false
            request.setValue(API.origin.absoluteString,forHTTPHeaderField:"Origin")
            request.setValue("application/json",forHTTPHeaderField:"Content-Type")
            #if DEBUG
            let environment = "sandbox"
            #else
            let environment = "production"
            #endif
            request.httpBody = try? JSONEncoder().encode(["installation":installation,"token":current,
                "version":Self.version,"build":Self.build,"locale":L("fr","en"),"environment":environment])
            let result = try? await URLSession.shared.data(for:request)
            failed = (result?.1 as? HTTPURLResponse)?.statusCode != 200
            if !failed && current.isEmpty { defaults.removeObject(forKey:"updates.remove") }
        }
    }
}

struct UpdateSettings: View {
    private let updates = AppUpdates.shared
    var body:some View {
        VStack(alignment:.leading,spacing:10) {
            Label("Version \(AppUpdates.version) (\(AppUpdates.build))", systemImage:"info.circle.fill")
                .font(.display(20)).foregroundStyle(Color.ink)
            if let version = updates.latest, AppUpdates.newer(version) {
                Link(L("Installer la version ","Update to ")+version,destination:AppUpdates.link).buttonStyle(.chunky(.outline))
            } else {
                HStack {
                    Text(updates.checking ? L("Vérification…","Checking…") :
                         updates.latest == nil ? L("Version en ligne indisponible","Couldn’t check for updates") : L("À jour","Up to date"))
                    Spacer()
                    Button { Task { await updates.check(force:true) } } label: {
                        Image(systemName:"arrow.clockwise").frame(width:44,height:44)
                    }.accessibilityLabel(L("Vérifier","Check for updates")).disabled(updates.checking)
                }
            }
            Divider()
            Toggle(L("Alertes de mise à jour","Update alerts"), isOn:Binding(get:{ updates.enabled },set:{ on in Task { await updates.set(on) } }))
                .font(.text(17,.heavy))
            Text(L("Partage la version et un identifiant de notification pour recevoir une alerte quand une mise à jour est disponible.",
                   "Share this app’s version and push identifier to get an alert when a new release is available."))
            if updates.denied {
                Link(L("Autoriser dans Réglages","Allow in iPhone Settings"),destination:URL(string:UIApplication.openSettingsURLString)!)
            }
            if updates.failed {
                Button(L("Échec de synchronisation. Réessayer","Couldn’t sync alerts. Retry")) { Task { await updates.refresh() } }
            }
        }.font(.text(15,.bold)).foregroundStyle(Color.ink).task { await updates.check() }
    }
}

struct UpdateBanner: View {
    private let updates = AppUpdates.shared
    var body:some View {
        if let version = updates.latest, AppUpdates.newer(version), updates.dismissed != version {
            HStack {
                Link(destination:AppUpdates.link) {
                    Label(L("Mise à jour disponible","Update available")+" · "+version,systemImage:"arrow.down.circle.fill")
                        .frame(maxWidth:.infinity,alignment:.leading)
                }
                Button {
                    updates.dismissed = version
                    UserDefaults.standard.set(version,forKey:"updates.hidden")
                } label: { Image(systemName:"xmark").frame(width:44,height:44) }
                .accessibilityLabel(L("Fermer","Dismiss"))
            }.font(.text(16,.heavy)).foregroundStyle(Color.ink).padding(.leading,16)
                .background(Color.mango,in:RoundedRectangle(cornerRadius:18)).padding(.horizontal)
        }
    }
}
