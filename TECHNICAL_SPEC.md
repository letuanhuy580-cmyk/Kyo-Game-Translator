# Kyo Game Translator — Technical Specification V1.0

**Trạng thái:** Thiết kế kỹ thuật mục tiêu; chưa phải implementation.  
**Target:** iOS jailbreak · Blue Archive trước tiên · Theos · `.dylib` + `.deb`.

## 1. Nền tảng và nguyên tắc
- Tweak native iOS jailbreak.
- Ngôn ngữ dự kiến: Objective-C / Objective-C++ với UIKit; Logos chỉ dùng ở điểm tích hợp cần thiết và đã kiểm tra.
- Build/package bằng Theos.
- Tách game adapter, translation engine, provider và presentation bằng interface.
- Không sửa server, tài khoản, gameplay, network protocol hoặc dữ liệu nguồn của game.
- Compile thành công không đồng nghĩa nghiệm thu runtime.

## 2. Kiến trúc module

```text
KyoGameTranslator/
├── Core/{TranslationPipeline,LanguageRegistry,ContextManager,
│         GlossaryManager,CacheManager,ModeRouter,Error}
├── Providers/{ProviderProtocol,OpenAI,Gemini,DeepL,Custom,Offline}
├── APIManager/{CredentialVault,ConnectionProfileStore,ModelCatalog,
│               ConnectionTester,UsageTracker,RoutingPolicy}
├── Capture/{TextCaptureProtocol,OCRAdapter,ManualInputAdapter}
├── GameAdapters/BlueArchive/{Adapter,Compatibility}
├── Presentation/{FloatingPanel,DialoguePresenter,
│                 OriginalTextController,OverlayCoordinator}
├── Preferences/{Settings,SettingsController}
├── Resources/
├── Tests/
└── Build/{Makefile,control}
```

Tên lớp/thư mục là contract kiến trúc; có thể đổi khi triển khai nhưng không được làm mất ranh giới trách nhiệm.

## 3. Luồng dữ liệu

```text
Game Adapter / OCR / Manual Input
              -> TextCapture DTO
              -> Normalize + Deduplicate
              -> Cache Lookup
              -> Context + Glossary
              -> Mode Router (Quick / AI Context / Hybrid)
              -> Provider Adapter
              -> Validate + Postprocess
              -> Floating Panel / Dialogue Presenter
```

Capture chỉ đọc text đang hiển thị hoặc nhận ảnh/văn bản được người dùng cung cấp. Pipeline không phụ thuộc UIKit/provider SDK; UI không gọi provider trực tiếp. Không ghi text game/bản dịch ra ổ đĩa mặc định.

## 4. DTO / contract

```text
KGTTextCapture {
  text: string;
  source: "ui_readonly" | "ocr" | "manual";
  gameID: string | null;
  gameVersion: string | null;
  screenRegion: Rect | null;
  captureID: string;
}

KGTTranslationRequest {
  requestID: string;
  sourceText: string;
  sourceLanguage: string | null;
  targetLanguage: string;
  mode: "quick" | "ai_context" | "hybrid";
  context: ContextPayload | null;
  glossaryVersion: string | null;
  profileID: string | null;
}

KGTTranslationResult {
  requestID: string;
  translatedText: string;
  providerID: string;
  modelID: string | null;
  status: "success" | "error";
  cacheHit: boolean;
  errorCode: string | null;
}

KGTConnectionProfile {
  profileID: string;
  providerID: string;
  credentialID: string;
  modelID: string;
  role: "quick" | "ai_context";
  enabled: boolean;
}

KGTGameCompatibility {
  gameID: string;
  gameVersion: string;
  captureMode: string;
  floatingPanelSupported: boolean;
  dialogueReplacementSupported: boolean;
  testStatus: "untested" | "passed" | "failed" | "disabled";
}
```

Đây là contract mô tả; schema cuối cùng sẽ được chốt trong source/tests. DTO không chứa API key/header. Credential chỉ được mở tại provider adapter khi cần request.

## 5. Provider, credential và routing
Provider adapter mục tiêu: OpenAI API, Gemini, DeepL, Custom HTTPS API và Offline engine.

Mỗi adapter cần liệt kê/kiểm tra capability/model khi API hỗ trợ, test kết nối, nhận request chuẩn hóa, trả error chuẩn, hỗ trợ timeout/cancellation, giới hạn payload và không log secret/prompt/text.

Credential Vault:
- Lưu credential bằng iOS Keychain.
- Profile tham chiếu credential ID, không sao chép secret.
- Hỗ trợ nhiều credential/provider; che key trong UI.
- Cảnh báo profile phụ thuộc khi xóa/sửa credential.
- Không tuyên bố an toàn tuyệt đối trên thiết bị jailbreak.

Connection Profile:
- Một profile = một provider + một credential + một model + vai trò.
- Một credential có thể được nhiều profile tham chiếu.
- Quick và AI Context có thể dùng profile khác nhau.
- Hybrid trả Quick trước, sau đó refine qua AI Context khi được bật.
- Fallback chỉ dùng profile được người dùng cho phép rõ ràng.
- Không xoay vòng API key để né quota/rate limit.
- Phân biệt auth, quota, rate limit, network, model và capability errors.
- Không báo chi phí chính xác nếu provider không cung cấp dữ liệu đáng tin.

## 6. Translation pipeline
1. Capture text qua adapter chỉ đọc hoặc OCR/manual.
2. Normalize ký tự/khoảng trắng/metadata.
3. Deduplicate theo fingerprint nội dung và context.
4. Cache key gồm text, cặp ngôn ngữ, profile/model và phiên bản glossary/context liên quan.
5. Context manager giữ tên riêng, thuật ngữ, xưng hô, giọng nhân vật; chỉ gửi lượng ngữ cảnh cần thiết.
6. Router chọn Quick, AI Context hoặc Hybrid.
7. Provider gọi bất đồng bộ, có timeout/cancel.
8. Validate kết quả rỗng, độ dài, ngôn ngữ và lỗi.
9. Presentation cập nhật main thread.
10. Cleanup buffer/text/image tạm.

Cache/history mặc định tối thiểu, có thể tắt/xóa. Không dùng nội dung game cho analytics.

## 7. OCR và Offline
- OCR nhận image buffer/vùng crop được cấp quyền; trả text, bounding boxes và confidence.
- Confidence thấp phải được đánh dấu hoặc cho phép chỉnh sửa.
- Ảnh tạm phải được giải phóng; không lưu screenshot mặc định.
- Offline provider phải có model/engine chạy cục bộ thật, công bố dung lượng, cặp ngôn ngữ và yêu cầu RAM.
- OCR, cache hoặc mock response không phải offline translation.
- Khi thiếu model/cặp ngôn ngữ, trả `OFFLINE_MODEL_UNAVAILABLE`; không âm thầm gửi dữ liệu lên mạng.

## 8. Blue Archive adapter
Blue Archive là target đầu tiên. Không giả định cấu trúc UI/tên class trước khi có kiểm chứng.

Adapter phải xác định đúng game/version, quan sát text đang hiển thị hoặc OCR fallback, chỉ bật replacement ở view/label đã test, không sửa gameplay/save/account/server/network. Khi UI không nhận diện được hoặc compatibility check fail, tắt replacement và chuyển sang floating panel. Không bypass anti-cheat/integrity/security. Nếu không thể tích hợp an toàn, chỉ dùng OCR/manual workflow bên ngoài tiến trình game.

## 9. Presentation/UI
- UIKit, theme Premium Glass, navy dark, blur/material và độ tương phản đủ đọc.
- Năm khu vực: Dashboard, Translate, Appearance, Engine/API Manager, Settings.
- Floating panel: drag, collapse, resize, pin, history, retranslate, mode switch, original text, hide/show.
- Dialogue presenter giữ nguyên text nguồn để khôi phục; xử lý bản dịch dài mà không phá layout.
- UI update trên main thread; network/OCR/model ở background.
- Có trạng thái loading, offline, provider error, unsupported language, capture unavailable và compatibility disabled.
- Panel tránh che vùng thao tác quan trọng.

## 10. Build/package
- Theos project tạo dynamic library và Debian package.
- Tách compile settings, game filter/integration target và preference UI.
- Không có key thật trong source, plist, binary, resource, CI log hoặc artifact.
- Package metadata khai báo dependencies cần thiết và thông tin cài/gỡ.
- CI fail khi phát hiện secret, test fail hoặc package lỗi.
- Chỉ công bố kiến trúc/iOS/jailbreak support sau build và runtime test; không suy ra tương thích từ compile success.

## 11. Error taxonomy

| Code | Ý nghĩa |
|---|---|
| INVALID_INPUT | Text rỗng/vượt giới hạn |
| OCR_LOW_CONFIDENCE | OCR không đủ tin cậy |
| CAPTURE_NOT_AVAILABLE | Capture không khả dụng |
| GAME_NOT_SUPPORTED | Chưa có adapter |
| GAME_VERSION_UNTESTED | Version chưa kiểm thử |
| REPLACEMENT_UNSUPPORTED | Không thể thay text an toàn |
| PROVIDER_UNAVAILABLE | Provider không phản hồi |
| AUTHENTICATION_FAILED | Credential không hợp lệ |
| RATE_LIMITED | Provider giới hạn request |
| QUOTA_EXCEEDED | Quota hết |
| MODEL_UNSUPPORTED | Model/capability không hỗ trợ |
| LANGUAGE_UNSUPPORTED | Cặp ngôn ngữ không hỗ trợ |
| OFFLINE_MODEL_UNAVAILABLE | Thiếu model offline |
| REQUEST_TIMEOUT | Quá thời gian |
| CANCELLED | Người dùng hủy |

Lỗi không được làm treo gameplay/UI chính; fallback tuân theo policy người dùng đã chọn.

## 12. Testing và release gates
Unit/integration tests: normalize, dedup, cache invalidation, glossary/context, provider success/error/timeout/rate-limit, secret redaction, routing/fallback, OCR confidence, offline unavailable, panel interaction, original text restore và cancellation.

Mỗi compatibility record cần thiết bị, iOS version, jailbreak/bootstrap, game version, adapter version, capture method, mode test, kết quả, lỗi đã biết và ngày kiểm tra.

Không phát hành nếu có secret trong artifact; có hành vi thay đổi gameplay/account/server hoặc né bảo vệ; replacement bật cho version chưa test; timeout/fallback có thể treo gameplay; test bảo mật quan trọng fail; hoặc README/spec không khớp implementation.

## 13. Implementation status

The development branch contains a source-level scaffold. Its current status is tracked in `IMPLEMENTATION_STATUS.md` and must be refreshed when code or CI changes.

Implemented in source:
- Theos tweak and PreferenceLoader bundle targets, package metadata and a rootful/rootless GitHub Actions workflow.
- Settings entry point linking to Translation Studio and Engine / API Manager.
- Provider account and connection-profile stores, with API credentials stored separately in iOS Keychain.
- HTTP request/response adapters for OpenAI Chat Completions, Gemini generateContent, DeepL translate and the documented Custom HTTPS JSON contract.
- Manual translation pipeline with Quick and AI Context modes, plus Hybrid Quick-first refinement.
- Manual Translation Studio and an API Manager with multiple provider accounts, profiles and a consent-gated connection test.
- A Premium Glass floating-panel view class and a Blue Archive adapter that remains fail-closed.

Not implemented or not verified:
- The tweak entry point remains inert and the Blue Archive bundle identifier remains a placeholder.
- Actual in-game text capture, OCR, overlay coordinator/presentation and Dialogue Replacement.
- A real on-device offline translation model.
- Persistent translation cache, glossary and character-context management.
- Provider capability/model discovery, reliable quota/usage reporting and automated unit/integration tests.
- Runtime loading of PreferenceLoader, live API-account tests and any Blue Archive game-version compatibility record.

The latest previously confirmed successful build is recorded in `IMPLEMENTATION_STATUS.md`. A successful CI build proves compilation/package creation only, not runtime or game compatibility.
