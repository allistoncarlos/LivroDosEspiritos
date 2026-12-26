import SwiftUI
import UIKit

/// Compartilha uma pergunta no Instagram Stories via URL scheme + pasteboard.
/// Requer `FacebookAppID` numérico no Info.plist (obrigatório pela Meta desde jan/2023).
enum InstagramStoriesShareService {
    enum Outcome: Equatable {
        case openedInstagramStories
        case systemShareFallback
        case failed(String)
    }

    /// Facebook App ID (developers.facebook.com), lido de Info.plist (`FacebookAppID`).
    /// Precisa ser numérico; string vazia desativa o deep link e usa a share sheet do sistema.
    static var facebookAppID: String {
        guard let plist = Bundle.main.object(forInfoDictionaryKey: "FacebookAppID") as? String else {
            return ""
        }
        let trimmed = plist.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.allSatisfy(\.isNumber) else { return "" }
        return trimmed
    }

    static var canOpenInstagramStories: Bool {
        guard let url = storiesURL else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    static var isConfigured: Bool {
        !facebookAppID.isEmpty
    }

    private static var storiesURL: URL? {
        guard isConfigured else { return nil }
        return URL(string: "instagram-stories://share?source_application=\(facebookAppID)")
    }

    @MainActor
    static func renderShareImage(for question: Question, isDailyQuestion: Bool = false) -> UIImage? {
        let card = QuestionShareCardView(question: question, isDailyQuestion: isDailyQuestion)
        let renderer = ImageRenderer(content: card)
        renderer.proposedSize = ProposedViewSize(
            width: QuestionShareCardView.canvasWidth,
            height: QuestionShareCardView.canvasHeight
        )
        renderer.scale = 1
        return renderer.uiImage
    }

    /// Tenta abrir o editor de Stories; se Instagram/App ID não estiverem disponíveis, devolve fallback.
    @MainActor
    static func shareToStories(image: UIImage) -> Outcome {
        guard let imageData = image.pngData() else {
            return .failed("Não foi possível gerar a imagem.")
        }

        guard isConfigured else {
            return .systemShareFallback
        }

        guard let url = storiesURL, UIApplication.shared.canOpenURL(url) else {
            return .systemShareFallback
        }

        let pasteboardItems: [[String: Any]] = [[
            "com.instagram.sharedSticker.backgroundImage": imageData,
            "com.instagram.sharedSticker.facebookAppID": facebookAppID
        ]]
        let options: [UIPasteboard.OptionsKey: Any] = [
            .expirationDate: Date().addingTimeInterval(60 * 5)
        ]
        UIPasteboard.general.setItems(pasteboardItems, options: options)
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
        return .openedInstagramStories
    }

    /// Reports the system share sheet's actual completion, cancellation or failure.
    @MainActor
    static func shareQuestion(_ question: Question, isDailyQuestion: Bool = false) -> Bool {
        let properties: [String: Any] = [
            "compartilhamento_id": UUID().uuidString,
            "pergunta_numero": question.number,
            "origem": isDailyQuestion ? "pergunta_do_dia" : "detalhe_pergunta"
        ]
        AnalyticsService.track(AnalyticsEvent.compartilhamentoIniciado, properties: properties)

        guard let image = renderShareImage(for: question, isDailyQuestion: isDailyQuestion),
              let presenter = topViewController() else {
            AnalyticsService.track(AnalyticsEvent.compartilhamentoFalhou, properties: properties)
            return false
        }

        let message = message(for: question, isDailyQuestion: isDailyQuestion)
        var activityItems: [Any] = [image]
        if !message.isEmpty {
            activityItems.insert(message, at: 0)
        }

        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, error in
            var outcomeProperties = properties
            if let activity {
                outcomeProperties["canal"] = activity.rawValue
            }
            let event: String
            if error != nil {
                event = AnalyticsEvent.compartilhamentoFalhou
            } else if completed {
                event = AnalyticsEvent.compartilhamentoConcluido
            } else {
                event = AnalyticsEvent.compartilhamentoCancelado
            }
            AnalyticsService.track(event, properties: outcomeProperties)
        }

        if let popover = controller.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(
                x: presenter.view.bounds.midX,
                y: presenter.view.bounds.midY,
                width: 0,
                height: 0
            )
            popover.permittedArrowDirections = []
        }

        presenter.present(controller, animated: true)
        return true
    }

    static func message(for question: Question, isDailyQuestion: Bool = false) -> String {
        let title = isDailyQuestion ? "Pergunta do Dia" : "Pergunta \(question.number)"
        let text = question.question.trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(title) — O Livro dos Espíritos\n\n\u{201C}\(text)\u{201D}\n\nCapítulo \(question.chapterNumber) — \(question.chapterTitle)"
    }

    @MainActor
    private static func topViewController() -> UIViewController? {
        let rootViewController = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?
            .rootViewController

        return topViewController(base: rootViewController)
    }

    @MainActor
    private static func topViewController(base: UIViewController?) -> UIViewController? {
        if let nav = base as? UINavigationController {
            return topViewController(base: nav.visibleViewController)
        }
        if let tab = base as? UITabBarController {
            return topViewController(base: tab.selectedViewController)
        }
        if let presented = base?.presentedViewController {
            return topViewController(base: presented)
        }
        return base
    }
}
