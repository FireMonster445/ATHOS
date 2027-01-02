import SwiftUI
import Darwin

// Keeps SpringBoard safe when ATHOS goes away: hooks point into this process, so they are taken out first
// (the same ending as JINSB's AppDelegate).
final class AthosLifecycle: NSObject, UIApplicationDelegate {
    private var term: DispatchSourceSignal?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .global(qos: .userInitiated))
        source.setEventHandler { athos_engine_remove_hooks(); exit(0) }
        source.resume()
        term = source
        athos_engine_prepare()
        return true
    }

    func applicationWillTerminate(_ application: UIApplication) {
        athos_engine_remove_hooks()
    }
}

@main
struct Athos: App {
    @UIApplicationDelegateAdaptor(AthosLifecycle.self) private var lifecycle
    var body: some Scene {
        WindowGroup { LaunchStudy().tint(.primary) }
    }
}

struct Field: Codable, Identifiable {
    let key, title, kind, initial: String
    let options: [String]
    var id: String { key }
}

typealias Schema = [String: [Field]]
