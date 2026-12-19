# Kyo Game Translator

**Thiết kế:** V1.0 · **Triển khai:** Specification-first scaffold, chưa có tweak runtime/package.  
**Nền tảng:** iOS jailbreak · **Game đầu tiên:** Blue Archive  
**Đầu ra mục tiêu:** `.dylib` và `.deb`

Kyo Game Translator là tweak dịch văn bản hiển thị trong game. Thiết kế gồm Floating Translation Panel, Dialogue Replacement khi tương thích, Quick / AI Context / Hybrid, OCR fallback và quản lý nhiều provider/API credentials.

## Quyết định V1.0
- Premium Glass UI: navy tối, kính mờ.
- Hai cách hiển thị: panel nổi và thay text ở presentation layer khi đã kiểm thử.
- Provider mục tiêu: OpenAI API, Gemini, DeepL, Custom API, Offline engine.
- BYOK, nhiều credential và connection profile; fallback phải được người dùng cho phép.
- Ngôn ngữ theo capability thực tế của provider/model/engine.
- Free quota phụ thuộc chính sách provider; offline translation cần model cục bộ thật.

## Cấu trúc repository
```text
Kyo-Game-Translator/
├── README.md
├── PRODUCT_SPEC.md
├── TECHNICAL_SPEC.md
├── SECURITY.md
├── .env.example
├── .gitignore
├── src/
├── config/
├── assets/
└── tests/
```

Cấu trúc source mục tiêu được mô tả trong `TECHNICAL_SPEC.md`.

## Giới hạn tích hợp game
Chỉ xử lý text hiển thị phục vụ dịch. Không thay đổi gameplay, dữ liệu account/server, file game hoặc network protocol; không né anti-cheat/cơ chế bảo vệ. Replacement chỉ bật trên game-version đã test; nếu không tương thích thì dùng panel, OCR hoặc nhập thủ công.

## Bảo mật
Không commit API key, token, cookie hoặc secret. Credential dự kiến lưu trong iOS Keychain; thiết bị jailbreak không được xem là môi trường bảo vệ tuyệt đối. Xem `SECURITY.md`.

## Trạng thái hiện tại
Repository mới có tài liệu và thư mục khung. Chưa có runtime, Theos Makefile/control, UI, OCR thật, dịch API thật, offline model, Blue Archive adapter, test suite hoặc artifact `.dylib`/`.deb`. Không xem dự án là build-ready cho đến khi các phần trên được triển khai và kiểm thử.
