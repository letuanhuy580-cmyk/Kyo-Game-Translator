# Kyo Game Translator

**Thiết kế:** V1.0 · **Nhánh phát triển:** `dev/theos-scaffold`  
**Nền tảng:** iOS jailbreak · **Game đầu tiên:** Blue Archive  
**Đầu ra mục tiêu:** `.dylib` và `.deb`

Kyo Game Translator là tweak dịch văn bản hiển thị trong game. Thiết kế gồm Floating Translation Panel, Dialogue Replacement khi tương thích, Quick / AI Context / Hybrid, OCR fallback và quản lý nhiều provider/API credentials.

## Quyết định V1.0
- Premium Glass UI: navy tối, kính mờ.
- Hai cách hiển thị: panel nổi và thay text ở presentation layer khi đã kiểm thử.
- Provider mục tiêu: OpenAI API, Gemini, DeepL, Custom API và Offline engine.
- BYOK, nhiều credential và connection profile; fallback phải được người dùng cho phép.
- Ngôn ngữ theo capability thực tế của provider/model/engine.
- Free quota phụ thuộc chính sách provider; offline translation cần model cục bộ thực sự.

## Cấu trúc dự án hiện tại

```text
Kyo-Game-Translator/
├── Makefile
├── control
├── KyoGameTranslator.plist
├── Tweak.xm
├── PRODUCT_SPEC.md
├── TECHNICAL_SPEC.md
├── SECURITY.md
├── DEVELOPMENT.md
├── src/
│   ├── Core/
│   ├── APIManager/
│   ├── UI/
│   └── GameAdapters/BlueArchive/
├── tests/
└── .github/workflows/build.yml
```

## Scaffold đã thêm
- Theos Makefile cho build rootful/rootless.
- Debian package metadata và GitHub Actions build workflow.
- Tweak entry point đang ở trạng thái inert.
- Translation provider contract và pipeline bất đồng bộ.
- Keychain credential vault và connection profile model.
- Reusable Premium Glass panel view và settings screen ban đầu.
- Blue Archive adapter fail-closed placeholder.

## Giới hạn tích hợp game
Không thay đổi gameplay, tài khoản, server, file game hoặc network protocol; không né anti-cheat/cơ chế bảo vệ. Bundle filter hiện dùng placeholder `com.example.bluearchive`, không phải bundle ID Blue Archive đã xác minh. Dialogue Replacement mặc định bị khóa cho tới khi có compatibility record thực tế.

## Bảo mật
Không commit API key, token, cookie hoặc secret. Credential dự kiến lưu trong iOS Keychain; thiết bị jailbreak không được xem là môi trường bảo vệ tuyệt đối. Xem `SECURITY.md`.

## Trạng thái hiện tại
Đây là **code scaffold**, chưa phải sản phẩm hoàn chỉnh. Chưa có provider HTTP adapters, OCR thật, offline model, capture text thực tế từ Blue Archive, floating window coordinator, compatibility tests hoặc bản phát hành đã kiểm tra trên thiết bị. Theo dõi `DEVELOPMENT.md` để biết giới hạn và lệnh build.
