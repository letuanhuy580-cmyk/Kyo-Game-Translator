import Foundation
import Translation
import SwiftUI
import UIKit
import NaturalLanguage

private enum KGTOfflineBridgeError: LocalizedError {
    case requiresIOS18
    case noActiveWindow

    var category: String {
        switch self {
        case .requiresIOS18: return "engine_unavailable"
        case .noActiveWindow: return "host_unavailable"
        }
    }

    var errorDescription: String? {
        switch self {
        case .requiresIOS18:
            return "Dịch ngoại tuyến bằng Apple Translation cần iOS 18 trở lên."
        case .noActiveWindow:
            return "Không tìm thấy màn hình game đang hoạt động để khởi chạy Apple Translation."
        }
    }
}

private struct KGTOfflineTranslationFailure: LocalizedError {
    let category: String
    let message: String
    let sourceLanguageHint: String?
    let targetLanguageHint: String?
    var errorDescription: String? { message }
}

private func kgtEncodedFailure(
    _ category: String,
    _ message: String,
    _ sourceLanguageHint: String? = nil,
    _ targetLanguageHint: String? = nil
) -> String {
    if let sourceLanguageHint, sourceLanguageHint != "und",
       let targetLanguageHint, !targetLanguageHint.isEmpty {
        return "KGTERR|\(category)|\(sourceLanguageHint)|\(targetLanguageHint)|\(message)"
    }
    return "KGTERR|\(category)|\(message)"
}

private func kgtDetectedSourceLanguage(_ text: String) -> String {
    let recognizer = NLLanguageRecognizer()
    recognizer.processString(text)
    return recognizer.dominantLanguage?.rawValue ?? "und"
}

@available(iOS 18.0, *)
@MainActor
private struct KGTOfflineTranslationTaskView: View {
    let text: String
    let target: Locale.Language
    let completion: (String?, String?) -> Void

    @State private var didComplete = false

    @ViewBuilder
    var body: some View {
        if #available(iOS 26.4, *) {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .translationTask(source: nil, target: target, preferredStrategy: .lowLatency) { session in
                    await runTranslation(using: session)
                }
        } else {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .translationTask(source: nil, target: target) { session in
                    await runTranslation(using: session)
                }
        }
    }

    @MainActor
    private func runTranslation(using session: TranslationSession) async {
        guard !didComplete else { return }
        do {
            // Request language assets explicitly while the system owns consent.
            try await session.prepareTranslation()
            guard !didComplete else { return }

            let response = try await session.translate(text)
            guard !didComplete else { return }
            didComplete = true
            completion(response.targetText, nil)
        } catch {
            guard !didComplete else { return }
            didComplete = true
            completion(nil, kgtEncodedFailure("session_failed", error.localizedDescription))
        }
    }
}

@available(iOS 18.0, *)
@MainActor
private final class KGTOfflineTranslationTaskOwner {
    private var completion: (String?, String?) -> Void
    private var didFinish = false
    var controller: UIViewController?
    var timeoutTask: Task<Void, Never>?

    init(completion: @escaping (String?, String?) -> Void) {
        self.completion = completion
    }

    func finish(_ translatedText: String?, errorMessage: String?) {
        guard !didFinish else { return }
        didFinish = true
        timeoutTask?.cancel()
        timeoutTask = nil

        if let controller = self.controller {
            controller.willMove(toParent: nil)
            controller.view.removeFromSuperview()
            controller.removeFromParent()
            self.controller = nil
        }

        let callback = completion
        completion = { _, _ in }
        callback(translatedText, errorMessage)
    }
}

@available(iOS 18.0, *)
@MainActor
private func kgtStartTranslationTask(
    text: String,
    target: Locale.Language,
    completion: @escaping (String?, String?) -> Void
) throws {
    let activeScenes = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .filter { $0.activationState == .foregroundActive }
    guard let window = activeScenes
        .flatMap({ $0.windows })
        .first(where: { $0.isKeyWindow }),
        let rootController = window.rootViewController else {
        throw KGTOfflineBridgeError.noActiveWindow
    }

    let owner = KGTOfflineTranslationTaskOwner(completion: completion)
    let taskView = KGTOfflineTranslationTaskView(
        text: text,
        target: target
    ) { translatedText, errorMessage in
        owner.finish(translatedText, errorMessage: errorMessage)
    }

    var parentController: UIViewController = rootController
    while let presented = parentController.presentedViewController {
        parentController = presented
    }

    let controller = UIHostingController(rootView: taskView)
    owner.controller = controller
    controller.view.backgroundColor = .clear
    controller.view.isOpaque = false
    controller.view.frame = parentController.view.bounds
    controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    // Keep a real, full-size presentation host for Apple's language consent
    // sheet. A 1x1 almost-transparent host can cause system UI to disappear
    // or attach to the wrong presentation context.
    controller.view.alpha = 1.0
    controller.view.isUserInteractionEnabled = false
    controller.view.accessibilityElementsHidden = true

    parentController.addChild(controller)
    parentController.view.addSubview(controller.view)
    controller.didMove(toParent: parentController)
    controller.view.setNeedsLayout()
    controller.view.layoutIfNeeded()

    // Language asset downloads may outlast a normal request timeout. Do not
    // destroy the Translation host after 30 seconds while iOS is preparing it.
    owner.timeoutTask = Task { @MainActor in
        try? await Task.sleep(nanoseconds: 180_000_000_000)
        guard !Task.isCancelled else { return }
        owner.finish(
            nil,
            errorMessage: kgtEncodedFailure("timeout", "Apple Translation chưa hoàn tất chuẩn bị ngôn ngữ sau 180 giây. Kiểm tra trạng thái tải gói ngôn ngữ trong iOS rồi thử lại.")
        )
    }
}

public typealias KGTOfflineBridgeCallback =
    @convention(c) (UInt, UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> Void

@_cdecl("KGTOfflineTranslate")
public func KGTOfflineTranslate(
    _ textPointer: UnsafePointer<CChar>?,
    _ targetPointer: UnsafePointer<CChar>?,
    _ context: UInt,
    _ callback: KGTOfflineBridgeCallback?
) {
    guard let callback else { return }
    guard let textPointer, let targetPointer else {
        let message = kgtEncodedFailure("invalid_request", "Yêu cầu dịch ngoại tuyến không hợp lệ.")
        message.withCString { callback(context, nil, $0) }
        return
    }

    let text = String(cString: textPointer)
    let targetCode = String(cString: targetPointer)
    guard !text.isEmpty, !targetCode.isEmpty else {
        let message = kgtEncodedFailure("invalid_request", "Văn bản hoặc ngôn ngữ đích đang trống.")
        message.withCString { callback(context, nil, $0) }
        return
    }

    Task { @MainActor in
        do {
            guard #available(iOS 18.0, *) else {
                throw KGTOfflineBridgeError.requiresIOS18
            }

            let requestedTarget = Locale.Language(identifier: targetCode)
            let availability: LanguageAvailability
            if #available(iOS 26.4, *) {
                availability = LanguageAvailability(preferredStrategy: .lowLatency)
            } else {
                availability = LanguageAvailability()
            }
            let supportedLanguages = await availability.supportedLanguages
            // Prefer an exact script/region match, then fall back to the same
            // base language when the system lists a more general variant.
            let requestedIdentifier = requestedTarget.minimalIdentifier
            let requestedLanguageCode = requestedTarget.languageCode?.identifier
            let target = supportedLanguages.first(where: {
                $0.minimalIdentifier.caseInsensitiveCompare(requestedIdentifier) == .orderedSame
            }) ?? supportedLanguages.first(where: {
                guard let candidateCode = $0.languageCode?.identifier,
                      let requestedLanguageCode else { return false }
                return candidateCode.caseInsensitiveCompare(requestedLanguageCode) == .orderedSame
            }) ?? requestedTarget

            // status(for:to:) detects the source language from a sample of text
            // and distinguishes a supported-but-not-downloaded pair from a
            // genuinely unsupported language pair.
            let sourceHint = kgtDetectedSourceLanguage(text)
            let targetHint = target.minimalIdentifier
            let status = try await availability.status(for: text, to: target)

            switch status {
            case .installed, .supported:
                try kgtStartTranslationTask(text: text, target: target) { translatedText, errorMessage in
                    if let translatedText, !translatedText.isEmpty {
                        translatedText.withCString { callback(context, $0, nil) }
                    } else {
                        let message = errorMessage ?? kgtEncodedFailure(
                            "session_failed",
                            "Apple Translation không thể hoàn tất bản dịch."
                        )
                        message.withCString { callback(context, nil, $0) }
                    }
                }
            case .unsupported:
                let failure = KGTOfflineTranslationFailure(
                    category: "unsupported_pair",
                    message: "Apple Translation không hỗ trợ cặp này (nguồn nhận diện: \(sourceHint) → đích: \(targetHint)).",
                    sourceLanguageHint: sourceHint,
                    targetLanguageHint: targetHint
                )
                throw failure
            @unknown default:
                let failure = KGTOfflineTranslationFailure(
                    category: "unsupported_pair",
                    message: "Apple Translation trả về trạng thái ngôn ngữ không xác định (nguồn: \(sourceHint) → đích: \(targetHint)).",
                    sourceLanguageHint: sourceHint,
                    targetLanguageHint: targetHint
                )
                throw failure
            }
        } catch {
            if let failure = error as? KGTOfflineTranslationFailure {
                let payload = kgtEncodedFailure(
                    failure.category,
                    failure.message,
                    failure.sourceLanguageHint,
                    failure.targetLanguageHint
                )
                payload.withCString { callback(context, nil, $0) }
            } else {
                let category = (error as? KGTOfflineBridgeError)?.category ?? "model_not_ready"
                let payload = kgtEncodedFailure(category, error.localizedDescription)
                payload.withCString { callback(context, nil, $0) }
            }
        }
    }
}
