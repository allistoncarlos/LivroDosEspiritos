import AmplitudeSwift
import Foundation

enum AnalyticsEvent {
    static let perguntaVisualizada = "Pergunta Visualizada"
    static let notificacaoDiariaAberta = "Notificação Diária Aberta"
    static let estadoNotificacaoVerificado = "Estado de Notificação Verificado"
    static let permissaoNotificacaoRespondida = "Permissão de Notificação Respondida"
    static let leituraConcluida = "Leitura Concluída"
}

enum AnalyticsService {
    private static let apiKey = "c49a67003fb51822e10b12e8fb9efa81"

    static let amplitude = Amplitude(
        configuration: Configuration(
            apiKey: apiKey,
            serverZone: .US,
            autocapture: .all
        )
    )

    static func track(_ eventName: String, properties: [String: Any]? = nil) {
        var enriched = properties ?? [:]
        let calendar = Calendar.current
        let now = Date()
        enriched["hora_local"] = calendar.component(.hour, from: now)
        enriched["dia_semana_local"] = calendar.component(.weekday, from: now)
        #if DEBUG
        enriched["ambiente"] = "development"
        #else
        enriched["ambiente"] = "production"
        #endif
        amplitude.track(eventType: eventName, eventProperties: enriched)
    }
}
