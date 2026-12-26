import SwiftUI
import UserNotifications

@main
struct LivroDosEspiritosWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var appDelegate
    @State private var store = BookDataStore()

    var body: some Scene {
        WindowGroup {
            QuestionReaderView()
                .environment(store)
                .environment(WatchNotificationHandler.shared)
                .task {
                    WatchNotificationHandler.shared.configure()
                    let center = UNUserNotificationCenter.current()
                    let settings = await center.notificationSettings()
                    trackAuthorization(settings.authorizationStatus, event: AnalyticsEvent.estadoNotificacaoVerificado)
                    if settings.authorizationStatus == .notDetermined {
                        _ = try? await center.requestAuthorization(options: [.alert, .sound])
                        let status = await center.notificationSettings().authorizationStatus
                        trackAuthorization(status, event: AnalyticsEvent.permissaoNotificacaoRespondida)
                        trackAuthorization(status, event: AnalyticsEvent.estadoNotificacaoVerificado)
                    }
                }
        }
    }

    private func trackAuthorization(_ status: UNAuthorizationStatus, event: String) {
        let value: String
        switch status {
        case .notDetermined: value = "not_determined"
        case .denied: value = "denied"
        case .authorized: value = "authorized"
        case .provisional: value = "provisional"
        @unknown default: value = "unknown"
        }
        AnalyticsService.track(event, properties: [
            "status": value,
            "habilitada": status == .authorized || status == .provisional
        ])
    }
}
