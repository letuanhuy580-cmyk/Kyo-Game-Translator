# Kyo Game Translator

**Thiết kế:** V1.0 · **Nhánh phát triển:** `dev/theos-scaffold`  
**Nền tảng:** iOS jailbreak · **Game đầu tiên:** Blue Archive  
**Đầu ra mục tiêu:** `.dylib` và `.deb`

Tweak hỗ trợ dịch văn bản game với Floating Translation Panel, Dialogue Replacement khi tương thích, Quick / AI Context / Hybrid, OCR fallback và nhiều provider/API credentials.

## Quyết định sản phẩm
- Premium Glass UI: navy tối, kính mờ.
- Hai cách hiển thị: panel nổi và thay text ở presentation layer khi đã kiểm thử.
- Provider mục tiêu: OpenAI API, Gemini, DeepL, Custom API, Offline engine.
- BYOK, nhiều credential và connection profile; fallback phải được người dùng cho phép.
- Ngôn ngữ theo capability thực tế; free quota tùy chính sách provider; offline cần model cục bộ thực sự.

## Source scaffold hiện tại
- Theos Makefile, package metadata, rootful/rootless CI.
- Asynchronous translation pipeline và Quick / AI Context / Hybrid routing service.
- HTTP adapter cho OpenAI, Gemini, DeepL và Custom HTTPS JSON API.
- Keychain Credential Vault, provider account store, connection profile store.
- API Manager UI và manual Translation Studio UI.
- Premium Glass panel view, Settings screen và Blue Archive fail-closed adapter.

## Giới hạn tích hợp game
Không thay đổi gameplay, account/server, file game hoặc network protocol; không né anti-cheat/cơ chế bảo vệ. Bundle filter còn là placeholder `com.example.bluearchive`, không phải bundle ID Blue Archive đã xác minh. Entry point hiện inert; actual in-game capture, overlay presentation và Dialogue Replacement chưa được bật.

## Bảo mật
Không commit API key, token, cookie hoặc secret. Credential lưu trong iOS Keychain; metadata/profile lưu riêng không chứa key. Thiết bị jailbreak không phải môi trường bảo vệ tuyệt đối. Xem `SECURITY.md`.

## Build and testing status
GitHub Actions đã build thành công gói rootful và rootless cho scaffold đầu tiên. Các module API Manager và Translation Studio đang được mở rộng và phải được build/test lại. Build success không chứng minh runtime tương thích hoặc dịch đúng.

Theo dõi `DEVELOPMENT.md` và `TECHNICAL_SPEC.md` để biết module và giới hạn hiện tại.
