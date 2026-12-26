import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var store: Store? = nil

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // Notificacao com app aberto: mostra + abre tela de alarme vibrando
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
        openAlarm(notification)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.content.userInfo["id"] as? String ?? ""
        Task { @MainActor in
            if response.actionIdentifier == "SNOOZE" || response.actionIdentifier == "DONE" {
                store?.handleAction(id: id, action: response.actionIdentifier)
            } else {
                openAlarm(response.notification)
            }
        }
        completionHandler()
    }

    private func openAlarm(_ notification: UNNotification) {
        let id = notification.request.content.userInfo["id"] as? String ?? ""
        Task { @MainActor in
            if let uuid = UUID(uuidString: id),
               let r = store?.reminders.first(where: { $0.id == uuid }) {
                store?.ringing = r
            }
        }
    }
}

@main
struct SukiLembraApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onAppear {
                    delegate.store = store
                    store.requestPermission()
                }
        }
    }
}
