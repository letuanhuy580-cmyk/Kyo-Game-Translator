# Kyo Game Translator — Product Specification V1.0

**Trạng thái:** Thiết kế sản phẩm đã chốt; implementation chưa hoàn thành.  
**Nền tảng:** iOS jailbreak · **Game đầu tiên:** Blue Archive · **Đầu ra:** `.dylib` và `.deb`.

## 1. Tầm nhìn

Kyo Game Translator là tweak hỗ trợ dịch nội dung đang hiển thị trong game trên iOS jailbreak. Sản phẩm ưu tiên bản dịch đúng ngữ cảnh/giọng nhân vật, giao diện không che gameplay và quyền kiểm soát API key, dữ liệu của người dùng.

Tài liệu này mô tả đích sản phẩm V1.0, không khẳng định tính năng đã được lập trình. Triển khai theo các phần có thể kiểm tra và nghiệm thu; không tự ý thu hẹp thành ứng dụng nhập văn bản đơn thuần.

## 2. Quyết định đã chốt

| Hạng mục | Quyết định |
|---|---|
| Tên | Kyo Game Translator |
| Nền tảng | iOS jailbreak |
| Định dạng | `.dylib` và `.deb` |
| Game đầu tiên | Blue Archive |
| Phạm vi | Sản phẩm đầy đủ theo release gates |
| Ngôn ngữ | Đa ngôn ngữ, theo capability thực tế của provider/model |
| Giao diện | Premium Glass: navy tối, kính mờ, dễ đọc |
| Hiển thị | Floating Translation Panel và Dialogue Replacement |
| Chế độ | Quick, AI Context, Hybrid |
| API | BYOK, đa provider, nhiều credential |
| Miễn phí | Offline engine và free quota của provider khi có; không cam kết quota cố định |

## 3. Phạm vi và giới hạn

### Trong phạm vi
- Thu nhận văn bản đang hiển thị qua adapter chỉ đọc khi khả dụng; OCR là phương án dự phòng.
- Pipeline dịch thống nhất hỗ trợ Quick, AI Context và Hybrid.
- Floating panel kéo, thu gọn, đổi kích thước và di chuyển.
- Dialogue Replacement ở lớp presentation khi adapter xác nhận tương thích; có thể xem lại nguyên văn.
- Quản lý nhiều provider, nhiều API key/credential và connection profile.
- Cache, glossary, ngữ cảnh và lịch sử theo lựa chọn người dùng.
- Đóng gói tweak thành `.dylib` và `.deb` bằng Theos.

### Giới hạn an toàn/tương thích
- Chỉ xử lý nội dung hiển thị để dịch; không thay đổi gameplay, tài khoản, dữ liệu máy chủ, vật phẩm, chiến đấu hoặc kết quả game.
- Không đọc/ghi bộ nhớ để thay đổi trạng thái game; không patch file game hoặc giao thức mạng.
- Không né anti-cheat, xác thực, DRM hay cơ chế bảo vệ.
- Tính năng tích hợp presentation chỉ bật cho game/phiên bản có adapter và kiểm thử cụ thể.
- Nếu Dialogue Replacement không an toàn/không tương thích, fallback sang Floating Panel.
- Từng tính năng tích hợp game phải có bật/tắt rõ ràng; tắt tweak không được làm hỏng dữ liệu game.

### Ngoài phạm vi
- Dịch voice/audio thời gian thực.
- Tự động hóa gameplay hoặc thao tác thay người chơi.
- Can thiệp server, tài khoản, kinh tế game, anti-cheat hay cơ chế bảo vệ.
- Cam kết hỗ trợ mọi game/phiên bản/ngôn ngữ trước khi kiểm thử.

## 4. Giao diện

Năm khu vực chính:

1. **Home / Dashboard:** trạng thái tweak, game hỗ trợ, provider/profile đang dùng, hoạt động gần đây và cảnh báo.
2. **Translate:** ngôn ngữ nguồn/đích, Quick / AI Context / Hybrid, thử dịch, glossary/ngữ cảnh.
3. **Appearance:** Premium Glass, độ trong suốt, cỡ chữ, kích thước/vị trí panel, hành vi thu gọn.
4. **Engine / API Manager:** provider, credentials, profiles, model, kiểm tra kết nối, routing, fallback và usage.
5. **Settings:** bật/tắt theo game, quyền riêng tư, cache, lịch sử, ngôn ngữ UI, log an toàn và reset.

### Floating Translation Panel
- Kéo thả, thu gọn/mở rộng, resize, ghim và lưu vị trí.
- Hiển thị bản dịch; có thể mở nguyên văn.
- Dịch lại, lịch sử, đổi chế độ dịch.
- Tránh che nút điều khiển; có toggle hide/show.
- Có trạng thái xử lý, lỗi mạng, provider bận và ngôn ngữ không hỗ trợ.

### Dialogue Replacement
- Chỉ thay text ở view/label được adapter nhận diện và đã kiểm thử.
- Cố giữ layout; cho phép hiện nguyên văn.
- Không sửa dữ liệu nguồn bên trong game hoặc gửi lệnh thay đổi game.
- Nếu không nhận diện được view, layout đổi hoặc test fail, fallback Floating Panel.

## 5. Translation Engine

Pipeline: `Game Adapter / OCR / Manual Input → Normalize → Deduplicate → Cache → Context + Glossary → Mode Router → Provider → Validate → Presentation`.

OCR chỉ nhận dạng ký tự, không dịch. Offline translation chỉ được xem là có thật khi có model/engine chạy cục bộ; không gắn nhãn offline cho OCR, cache hoặc mock.

### Chế độ
- **Quick:** ưu tiên tốc độ/chi phí; dùng profile nhanh (NMT/provider dịch hoặc model nhanh).
- **AI Context:** dùng ngữ cảnh, glossary, tên riêng, xưng hô và giọng nhân vật qua profile AI.
- **Hybrid:** hiển thị Quick trước; sau đó có thể tinh chỉnh bằng AI Context khi bật. Không được treo UI hoặc cập nhật ngoài ý muốn.

Không giả định provider hỗ trợ mọi model/ngôn ngữ. Capability phải được xác minh và báo rõ khi không hỗ trợ.

## 6. Provider, Credential và Connection Profile

Provider mục tiêu: OpenAI API, Google Gemini, DeepL, Custom API và Offline engine. Mỗi adapter chỉ được hiển thị sẵn sàng sau khi có implementation/test.

- **Provider:** nhà cung cấp dịch vụ.
- **Credential:** thông tin xác thực thuộc một provider; một provider có thể có nhiều credential.
- **Connection Profile:** tham chiếu một credential, model, capability và vai trò Quick hoặc AI Context.
- Một credential có thể được nhiều profile dùng; mỗi profile chỉ dùng một credential/provider tại một thời điểm.

API Manager phải hỗ trợ thêm/sửa/xóa provider, credential và profile; chọn model đã kiểm tra; test kết nối; gán profile cho Quick/AI Context; cấu hình Hybrid; hiển thị trạng thái lỗi/usage khi có dữ liệu đáng tin cậy.

Fallback chỉ sang profile dự phòng người dùng cho phép rõ ràng. Không xoay vòng key để né rate limit/quota hoặc điều khoản provider. Khi xóa credential đang được dùng phải cảnh báo. Usage/chi phí chỉ là số chính xác khi provider cung cấp; ước tính phải ghi rõ.

### Miễn phí và Offline
- Free quota chỉ dùng khi nhà cung cấp có cung cấp; điều kiện có thể thay đổi.
- Offline cần model thực, dung lượng, ngôn ngữ hỗ trợ và kiểm tra bộ nhớ/hiệu năng thiết bị.
- Chọn offline thì không gửi văn bản lên mạng.
- Thiếu model/cặp ngôn ngữ phải báo rõ, không tự chuyển sang API.
- ChatGPT và OpenAI API là hai hệ thống sử dụng riêng; tuy nhiên một số gói Pro đủ điều kiện hiện có thể nhận API credits sau khi chủ tài khoản chủ động liên kết subscription với API organization. Không mặc định credit này đã được kích hoạt hoặc luôn còn; phải kiểm tra điều kiện, số dư và ngày hết hạn trong API Platform.

## 7. Quyền riêng tư và bảo mật
- Không hardcode key/token/secret trong source, dylib, deb, log hoặc artifact.
- Lưu credential bằng iOS Keychain; không tuyên bố bảo vệ tuyệt đối trên thiết bị jailbreak.
- Không log văn bản game, bản dịch, prompt, screenshot hay authorization header mặc định.
- Chỉ gửi nội dung tới provider sau khi người dùng cấu hình và đồng ý.
- Cache/lịch sử/glossary/ngữ cảnh có thể tắt và xóa; không lưu nội dung game lâu dài mặc định.
- Custom endpoint ưu tiên HTTPS và xác minh chứng chỉ.
- Log chỉ lưu metadata cần thiết: request ID, timestamp, duration và error code.

## 8. Blue Archive adapter và tương thích

Mỗi adapter phải khai báo game/version đã kiểm thử, nguồn text, vùng UI hỗ trợ, trạng thái panel/replacement, hiệu năng và lỗi đã biết. Không giả định tên class, cấu trúc UI hoặc khả năng tương thích khi chưa xác minh. Khi game update làm adapter lỗi, phải tắt replacement và fallback an toàn.

## 9. Tiêu chí nghiệm thu
- Build/install/uninstall `.deb` và tạo `.dylib` qua Theos.
- Năm khu vực UI hoạt động nhất quán theo Premium Glass.
- Panel kéo/thu gọn/resize ổn định.
- Replacement chỉ bật ở phiên bản tương thích; fallback hoạt động.
- Quick, AI Context, Hybrid chạy bằng profile đã cấu hình.
- Quản lý nhiều provider, credential và profile; không lộ secret.
- OCR không bị nhầm là offline translation.
- Cache/dedup, glossary/context, timeout/cancel hoạt động.
- Lỗi provider không làm treo gameplay/UI chính.
- Không có hành vi thay đổi gameplay/tài khoản/server hoặc né cơ chế bảo vệ.
- Ma trận tương thích ghi rõ thiết bị, iOS, game version, capture method và kết quả.

## 10. Quản lý thay đổi

Các quyết định ở mục 2 không được tự ý thu hẹp. Mọi thay đổi scope, quyền riêng tư, bảo mật, provider hoặc tương thích phải được cập nhật tài liệu và review trước khi triển khai.
