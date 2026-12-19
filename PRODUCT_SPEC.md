# Kyo Game Translator — Product Specification V1.0

## 1. Mục đích

Tạo công cụ hỗ trợ dịch nội dung game theo cách an toàn, có kiểm soát và không can thiệp vào tiến trình game trừ khi đặc tả tương thích đã được chấp thuận.

## 2. Phạm vi

### Trong phạm vi V1.0

- Cho người dùng nhập hoặc cung cấp văn bản nguồn.
- Gửi văn bản qua một interface dịch thuật có thể thay thế.
- Hiển thị kết quả dịch trong giao diện ứng dụng.
- Cho phép người dùng lựa chọn ngôn ngữ nguồn và ngôn ngữ đích.
- Quản lý cài đặt cục bộ.
- Ghi nhật ký thao tác ở mức tối thiểu, không ghi nội dung nhạy cảm.
- Cung cấp cấu hình nhà cung cấp dịch bằng biến môi trường.

### Ngoài phạm vi V1.0

- Can thiệp vào bộ nhớ, tiến trình hoặc cơ chế game.
- Inject DLL, patch game, hook API game hoặc sửa file game.
- Chụp và nhận diện văn bản từ màn hình mặc định khi chưa có đặc tả tương thích.
- Overlay mặc định lên cửa sổ game.
- Tự động tải, phân phối hoặc sử dụng model AI.
- Thu thập dữ liệu người dùng từ xa.

## 3. Người dùng mục tiêu

- Người chơi cần hỗ trợ dịch nội dung game.
- Người đóng góp kỹ thuật hoặc dịch thuật đang phát triển công cụ.
- Người dùng coi trọng quyền riêng tư và quyền kiểm soát dữ liệu.

## 4. Yêu cầu chức năng

| ID | Yêu cầu |
|---|---|
| FR-01 | Người dùng phải nhập được văn bản nguồn hoặc chọn đầu vào đã được cung cấp. |
| FR-02 | Người dùng phải chọn ngôn ngữ nguồn và ngôn ngữ đích. |
| FR-03 | Hệ thống phải cung cấp kết quả dịch qua interface thống nhất. |
| FR-04 | Giao diện phải hiển thị rõ trạng thái đang xử lý, thành công và lỗi. |
| FR-05 | Người dùng phải có thể sao chép hoặc xóa kết quả. |
| FR-06 | Cấu hình bí mật phải đọc từ environment hoặc secret store; không được lưu trong source. |
| FR-07 | Hệ thống phải không gửi dữ liệu ra ngoài khi người dùng chưa cấu hình provider dịch hoặc chưa đồng ý. |
| FR-08 | Nhật ký phải loại bỏ bí mật, API key, cookie và dữ liệu cá nhân. |
| FR-09 | Mọi tính năng can thiệp game phải mặc định tắt và yêu cầu opt-in riêng. |
| FR-10 | Mỗi game được hỗ trợ phải có hồ sơ tương thích theo từng phiên bản và kết quả kiểm tra đã thực hiện. |

## 5. Yêu cầu phi chức năng

- **Hiệu năng:** Bản dịch giao diện không được làm treo luồng điều khiển chính.
- **Độ tin cậy:** Lỗi provider phải được xử lý bằng thông báo có thể hiểu và không làm rò rỉ dữ liệu.
- **Bảo mật:** API key nằm ngoài repository và không xuất hiện trong log.
- **Khả năng thay thế:** OCR, dịch thuật, capture và presentation đều qua interface hoặc adapter.
- **Khả năng kiểm thử:** Pipeline core có thể chạy với provider giả lập.
- **Khả năng tương thích:** Không hỗ trợ can thiệp game trước khi xây dựng hồ sơ tương thích.
- **Khả năng quan sát:** Chỉ log trạng thái, mã lỗi, timing và correlation ID; tránh nội dung game hoặc prompt.

## 6. Quy tắc dữ liệu và quyền riêng tư

- Không lưu văn bản game, kết quả dịch hoặc hình ảnh mặc định trên ổ đĩa nếu người dùng không chọn.
- Người dùng phải được thông báo trước khi dữ liệu được gửi tới dịch vụ bên thứ ba.
- Không theo dõi, telemetry hoặc phân tích hành vi nếu chưa có đồng ý riêng.
- Khi xóa dữ liệu cục bộ, ứng dụng phải xóa cả cache và nhật ký chứa dữ liệu nhạy cảm.
- Các dữ liệu có thể nhận diện người dùng chỉ được thu thập khi có cơ sở và cơ chế minh bạch.

## 7. Tiêu chí chấp nhận V1.0

- Có đủ tài liệu mục tiêu, phạm vi, kiến trúc, bảo mật và kế hoạch.
- Repository không chứa API key hoặc secret thật.
- Không có mã truy cập tiến trình, memory, window hook, injection hoặc patch game.
- Người dùng có thể chạy luồng nhập văn bản và dịch bằng provider giả lập hoặc cấu hình an toàn.
- Có kiểm thử cấu hình chứng minh bí mật không bị ghi vào repository hoặc log.
- Mọi phần chưa hoàn thiện được ghi rõ trong tài liệu.

## 8. Quy tắc thay đổi

- Không thay đổi các quyết định đã chốt khi chưa có yêu cầu rõ ràng.
- Mọi thay đổi ảnh hưởng scope, privacy, security hoặc compatibility phải có PR riêng và cập nhật tài liệu.
- Mã can thiệp game cần được chặn cho đến khi có đặc tả tương thích từng tựa game và kết quả kiểm tra tương ứng.
