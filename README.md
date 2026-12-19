# Kyo Game Translator

**Phiên bản:** V1.0  
**Trạng thái:** Khởi tạo tài liệu và cấu trúc dự án; chưa triển khai mã can thiệp game.

Kyo Game Translator là dự án xây dựng công cụ hỗ trợ dịch nội dung game theo hướng ưu tiên quyền riêng tư, kiểm soát dữ liệu và khả năng kiểm tra tương thích.

## Mục tiêu

- Cung cấp luồng dịch nội dung game bằng OCR hoặc đầu vào văn bản do người dùng lựa chọn.
- Hỗ trợ hiển thị bản dịch theo cách không làm thay đổi trải nghiệm game.
- Giữ API key và dữ liệu nhạy cảm ngoài phạm vi repository.
- Thiết kế module hóa để có thể thay thế OCR, dịch thuật và giao diện mà không cần viết lại toàn bộ hệ thống.
- Dừng mọi triển khai can thiệp game cho đến khi có đặc tả tương thích và kiểm tra theo từng tựa game.

## Kiến trúc V1.0

```text
Kyo-Game-Translator/
├── README.md
├── PRODUCT_SPEC.md
├── TECHNICAL_SPEC.md
├── SECURITY.md
├── .env.example
├── .gitignore
├── src/             # Mã ứng dụng; chưa triển khai can thiệp game
├── config/          # Cấu hình mẫu, không chứa bí mật
├── assets/          # Tài nguyên tĩnh
└── tests/           # Kiểm thử đơn vị, tích hợp và tương thích
```

Luồng xử lý dự kiến: `Capture/Người dùng nhập văn bản -> tiền xử lý -> OCR (nếu cần) -> dịch thuật -> lọc/kiểm tra -> hiển thị`. Giao diện, OCR và dịch thuật giao tiếp qua các interface nội bộ; không truy cập trực tiếp vào lệnh can thiệp game trong V1.0.

## Tính năng

### Trạng thái ưu tiên V1.0

- Nhập văn bản thủ công.
- Cấu hình nhà cung cấp dịch thuật bằng biến môi trường.
- Hiển thị bản dịch trong giao diện ứng dụng.
- Ghi nhật ký tối thiểu, loại bỏ dữ liệu nhạy cảm.
- Quản lý cấu hình và tôn trọng quyền riêng tư người dùng.
- Kiểm tra bảo mật trước khi phát hành.

### Chưa triển khai

- Mã can thiệp vào tiến trình game.
- OCR và chụp màn hình thực tế.
- Bổ sung overlay vào game.
- Tự động phát hiện cửa sổ, tiến trình hoặc vùng dịch.
- Cơ chế gọi API dịch thật.

Các mục trên cần đặc tả chi tiết, cơ chế opt-in và kiểm tra tương thích với từng game trước khi triển khai.

## Bảo mật

Không lưu API key, token, cookie hoặc dữ liệu cá nhân trong repository. Xem `SECURITY.md` để biết quy tắc xử lý bí mật và dữ liệu người dùng.

## Kế hoạch phát triển

1. Hoàn thiện đặc tả và ký kết các quyết định V1.0.
2. Xác định nền tảng runtime, ngôn ngữ và framework được chọn.
3. Dựng khung cấu trúc module và cấu hình mẫu.
4. Triển khai nhập văn bản và pipeline dịch giả lập.
5. Kiểm thử OCR độc lập với dữ liệu do người dùng cung cấp.
6. Thực hiện đánh giá tương thích trước mọi tích hợp can thiệp game.
7. Thêm hiển thị overlay chỉ sau khi đã được phê duyệt cho từng game/phiên bản.

Mọi thay đổi có thể ảnh hưởng phạm vi, dữ liệu hoặc can thiệp game phải được cập nhật vào tài liệu và đánh giá trước khi lập trình.
