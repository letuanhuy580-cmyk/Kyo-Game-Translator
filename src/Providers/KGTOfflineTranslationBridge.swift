import Foundation
import NaturalLanguage
import Translation

private enum KGTOfflineBridgeError: LocalizedError {
    case requiresIOS18
    case cannotDetectSource
    case unsupportedLanguagePair
    case languageAssetsMissing
    case emptyResult

    var errorDescription: String? {
        switch self {
        case .requiresIOS18:
            return "Dịch ngoại tuyến bằng Apple Translation cần iOS 18 trở lên."
        case .cannotDetectSource:
            return "Không nhận diện được ngôn ngữ nguồn. Hãy quét đoạn văn bản dài và rõ hơn."
        case .unsupportedLanguagePair:
            return "Apple Translation chưa hỗ trợ cặp ngôn ngữ này trên thiết bị."
        case .languageAssetsMissing:
            return "Cặp ngôn ngữ được hỗ trợ nhưng gói dịch chưa có trên máy. Mở ứng dụng Dịch của Apple, tải ngôn ngữ nguồn và Tiếng Việt rồi thử lại."
        case .emptyResult:
            return "Apple Translation không trả về bản dịch."
        }
    }
}

@available(iOS 18.0, *)
@MainActor
private func kgtTranslateLocally(_ text: String, targetCode: String) async throws -> String {
    let recognizer = NLLanguageRecognizer()
    recognizer.processString(text)

    guard let sourceCode = recognizer.dominantLanguage?.rawValue,
          !sourceCode.isEmpty,
          sourceCode != "und" else {
        throw KGTOfflineBridgeError.cannotDetectSource
    }

    let source = Locale.Language(identifier: sourceCode)
    let target = Locale.Language(identifier: targetCode)
    let availability = LanguageAvailability(preferredStrategy: .lowLatency)
    let status = await availability.status(from: source, to: target)

    switch status {
    case .installed:
        let session = TranslationSession(
            installedSource: source,
            target: target,
            preferredStrategy: .lowLatency
        )
        let response = try await session.translate(text)
        let translated = response.targetText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !translated.isEmpty else {
            throw KGTOfflineBridgeError.emptyResult
        }
        return translated
    case .supported:
        throw KGTOfflineBridgeError.languageAssetsMissing
    case .unsupported:
        throw KGTOfflineBridgeError.unsupportedLanguagePair
    @unknown default:
        throw KGTOfflineBridgeError.unsupportedLanguagePair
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
            let translated = try await kgtTranslateLocally(text, targetCode: targetCode)
            translated.withCString { callback(context, $0, nil) }
        } catch {
            let message = error.localizedDescription
            message.withCString { callback(context, nil, $0) }
        }
    }
}
