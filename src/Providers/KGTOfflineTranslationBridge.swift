import Foundation
import Translation
import SwiftUI
import UIKit

private enum KGTOfflineBridgeError: LocalizedError {
    case requiresIOS18
    case unsupportedLanguagePair
    case noActiveWindow

    var category: String {
        switch self {
        case .requiresIOS18: return "engine_unavailable"
        case .unsupportedLanguagePair: return "unsupported_pair"
        case .noActiveWindow: return "host_unavailable"
        }
    }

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

private struct KGTOfflineTranslationFailure: LocalizedError {
    let category: String
    let message: String
    var errorDescription: String? { message }
}

private func kgtEncodedFailure(_ category: String, _ message: String) -> String {
    return "KGTERR|\(category)|\(message)"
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
                    completion(nil, kgtEncodedFailure("session_failed", error.localizedDescription))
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
            errorMessage: kgtEncodedFailure("timeout", "Apple Translation không phản hồi sau 30 giây. Hãy kiểm tra gói ngôn ngữ hoặc thử lại.")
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

            let target = Locale.Language(identifier: targetCode)
            let availability = LanguageAvailability()
            // Availability errors are reported separately from an unsupported pair.
            do {
                // Let Apple identify the source from the whole OCR sample instead of
                // forcing a noisy single-label guess from a partial string.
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
                    throw KGTOfflineBridgeError.unsupportedLanguagePair
                @unknown default:
                    throw KGTOfflineBridgeError.unsupportedLanguagePair
                }
            } catch let bridgeError as KGTOfflineBridgeError {
                throw bridgeError
            } catch {
                throw KGTOfflineTranslationFailure(
                    category: "model_not_ready",
                    message: error.localizedDescription
                )
            }
        } catch {
            let category = (error as? KGTOfflineBridgeError)?.category
                ?? (error as? KGTOfflineTranslationFailure)?.category
                ?? "session_failed"
            let message = kgtEncodedFailure(category, error.localizedDescription)
            message.withCString { callback(context, nil, $0) }
        }
    }
}
