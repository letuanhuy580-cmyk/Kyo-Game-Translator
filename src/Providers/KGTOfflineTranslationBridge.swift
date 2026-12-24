import Foundation
import Translation
import SwiftUI
import UIKit
import NaturalLanguage

private func kgtLanguageBaseCode(_ identifier: String) -> String {
    let normalized = identifier.replacingOccurrences(of: "_", with: "-").lowercased()
    return normalized.split(separator: "-").first.map(String.init) ?? normalized
}

// Apple Translation rejects a same-language pair (for example vi -> vi).
// Only short-circuit when a separate detector is highly confident that the
// OCR sample is already in the requested target language. All other samples
// continue through Apple's own whole-text language detection.
private func kgtIsAlreadyInTargetLanguage(_ text: String, targetCode: String) -> Bool {
    guard text.count >= 20 else { return false }

    let recognizer = NLLanguageRecognizer()
    recognizer.processString(text)
    guard let detectedLanguage = recognizer.dominantLanguage else { return false }

    let confidence = recognizer.languageHypotheses(withMaximum: 1)[detectedLanguage] ?? 0
    guard confidence >= 0.85 else { return false }

    return kgtLanguageBaseCode(detectedLanguage.rawValue) == kgtLanguageBaseCode(targetCode)
}

private enum KGTOfflineBridgeError: LocalizedError {
    case requiresIOS18
    case unsupportedLanguagePair
    case noActiveWindow

    var errorDescription: String? {
        switch self {
        case .requiresIOS18:
            return "Dịch ngoại tuyến bằng Apple Translation cần iOS 18 trở lên."
        case .unsupportedLanguagePair:
            return "Apple Translation chưa hỗ trợ cặp ngôn ngữ này trên thiết bị."
        case .noActiveWindow:
            return "Không tìm thấy màn hình game đang hoạt động để khởi chạy Apple Translation."
        }
    }
}

@available(iOS 18.0, *)
@MainActor
private struct KGTOfflineTranslationTaskView: View {
    let text: String
    let target: Locale.Language
    let completion: (String?, String?) -> Void

    @State private var didComplete = false

    var body: some View {
        Color.clear
            .frame(width: 1, height: 1)
            .translationTask(source: nil, target: target) { session in
                guard !didComplete else { return }
                do {
                    let response = try await session.translate(text)
                    guard !didComplete else { return }
                    didComplete = true
                    completion(response.targetText, nil)
                } catch {
                    guard !didComplete else { return }
                    didComplete = true
                    completion(nil, error.localizedDescription)
                }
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

    let controller = UIHostingController(rootView: taskView)
    owner.controller = controller
    controller.view.backgroundColor = .clear
    controller.view.frame = CGRect(x: 1, y: 1, width: 1, height: 1)
    controller.view.alpha = 0.01
    controller.view.isUserInteractionEnabled = false

    var parentController: UIViewController = rootController
    while let presented = parentController.presentedViewController {
        parentController = presented
    }
    parentController.addChild(controller)
    parentController.view.addSubview(controller.view)
    controller.didMove(toParent: parentController)

    // Never leave the caller waiting if the Translation task never becomes ready.
    owner.timeoutTask = Task { @MainActor in
        try? await Task.sleep(nanoseconds: 30_000_000_000)
        guard !Task.isCancelled else { return }
        owner.finish(
            nil,
            errorMessage: "Apple Translation không phản hồi sau 30 giây. Hãy kiểm tra gói ngôn ngữ hoặc thử lại."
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
        let message = "Yêu cầu dịch ngoại tuyến không hợp lệ."
        message.withCString { callback(context, nil, $0) }
        return
    }

    let text = String(cString: textPointer)
    let targetCode = String(cString: targetPointer)
    guard !text.isEmpty, !targetCode.isEmpty else {
        let message = "Văn bản hoặc ngôn ngữ đích đang trống."
        message.withCString { callback(context, nil, $0) }
        return
    }

    Task { @MainActor in
        do {
            guard #available(iOS 18.0, *) else {
                throw KGTOfflineBridgeError.requiresIOS18
            }

            let target = Locale.Language(identifier: targetCode)
            if kgtIsAlreadyInTargetLanguage(text, targetCode: targetCode) {
                // The OCR text is already in the requested language; return it
                // as a successful no-op instead of asking Apple to translate vi -> vi.
                text.withCString { callback(context, $0, nil) }
                return
            }

            let availability = LanguageAvailability()
            // Let Apple identify the source from the whole OCR sample instead of
            // forcing a noisy single-label guess from a partial string.
            let status = try await availability.status(for: text, to: target)

            switch status {
            case .installed, .supported:
                try kgtStartTranslationTask(text: text, target: target) { translatedText, errorMessage in
                    if let translatedText, !translatedText.isEmpty {
                        translatedText.withCString { callback(context, $0, nil) }
                    } else {
                        let message = errorMessage ?? "Apple Translation không thể hoàn tất bản dịch."
                        message.withCString { callback(context, nil, $0) }
                    }
                }
            case .unsupported:
                throw KGTOfflineBridgeError.unsupportedLanguagePair
            @unknown default:
                throw KGTOfflineBridgeError.unsupportedLanguagePair
            }
        } catch {
            let message = error.localizedDescription
            message.withCString { callback(context, nil, $0) }
        }
    }
}
