import Foundation
import NaturalLanguage
import Translation
import SwiftUI
import UIKit

private enum KGTOfflineBridgeError: LocalizedError {
    case requiresIOS18
    case cannotDetectSource
    case unsupportedLanguagePair
    case noActiveWindow

    var errorDescription: String? {
        switch self {
        case .requiresIOS18:
            return "Dịch ngoại tuyến bằng Apple Translation cần iOS 18 trở lên."
        case .cannotDetectSource:
            return "Không nhận diện được ngôn ngữ nguồn. Hãy quét đoạn văn bản dài và rõ hơn."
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
    let source: Locale.Language
    let target: Locale.Language
    let completion: (String?, String?) -> Void

    @State private var didComplete = false

    var body: some View {
        Color.clear
            .frame(width: 1, height: 1)
            .translationTask(source: source, target: target) { session in
                guard !didComplete else { return }
                do {
                    let response = try await session.translate(text)
                    didComplete = true
                    completion(response.targetText, nil)
                } catch {
                    didComplete = true
                    completion(nil, error.localizedDescription)
                }
            }
    }
}

@available(iOS 18.0, *)
@MainActor
private func kgtStartTranslationTask(
    text: String,
    source: Locale.Language,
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

    var taskController: UIHostingController<KGTOfflineTranslationTaskView>?
    let taskView = KGTOfflineTranslationTaskView(
        text: text,
        source: source,
        target: target
    ) { translatedText, errorMessage in
        if let controller = taskController {
            controller.willMove(toParent: nil)
            controller.view.removeFromSuperview()
            controller.removeFromParent()
            taskController = nil
        }
        completion(translatedText, errorMessage)
    }

    let controller = UIHostingController(rootView: taskView)
    taskController = controller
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

            let recognizer = NLLanguageRecognizer()
            recognizer.processString(text)
            guard let sourceCode = recognizer.dominantLanguage?.rawValue,
                  !sourceCode.isEmpty,
                  sourceCode != "und" else {
                throw KGTOfflineBridgeError.cannotDetectSource
            }

            let source = Locale.Language(identifier: sourceCode)
            let target = Locale.Language(identifier: targetCode)
            let availability = LanguageAvailability()
            let status = await availability.status(from: source, to: target)

            switch status {
            case .installed, .supported:
                // SwiftUI's translationTask provides the TranslationSession and
                // can ask permission to download a missing language pack.
                try kgtStartTranslationTask(
                    text: text,
                    source: source,
                    target: target
                ) { translatedText, errorMessage in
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
