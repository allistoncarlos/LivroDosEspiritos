import AmplitudeSwift
import Foundation

enum AnalyticsEvent {
    static let parteVisualizada = "Parte Visualizada"
    static let capituloVisualizado = "Capítulo Visualizado"
    static let perguntaVisualizada = "Pergunta Visualizada"
    static let buscaRealizada = "Busca Realizada"
    static let notificacaoDiariaConfigurada = "Notificação Diária Configurada"
    static let notificacaoDiariaAberta = "Notificação Diária Aberta"
    static let linkDeContatoClicado = "Link de Contato Clicado"
    static let perguntaCompartilhadaInstagram = "Pergunta Compartilhada Instagram"
    static let clique = "Clique"
    static let permissaoNotificacaoRespondida = "Permissão de Notificação Respondida"
    static let estadoNotificacaoVerificado = "Estado de Notificação Verificado"
    static let notificacaoDiariaAgendada = "Notificação Diária Agendada"
    static let notificacaoDiariaEntregue = "Notificação Diária Entregue"
    static let resultadoBuscaSelecionado = "Resultado de Busca Selecionado"
    static let compartilhamentoIniciado = "Compartilhamento Iniciado"
    static let compartilhamentoConcluido = "Compartilhamento Concluído"
    static let compartilhamentoCancelado = "Compartilhamento Cancelado"
    static let compartilhamentoFalhou = "Compartilhamento Falhou"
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
        // Amplitude queues and uploads events asynchronously on its own serial queue.
        amplitude.track(eventType: eventName, eventProperties: enriched)
    }
}
