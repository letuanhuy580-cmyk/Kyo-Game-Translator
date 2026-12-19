# Kyo Game Translator — Security Policy

## 1. Nguyên tắc bảo vệ

Ưu tiên không thu thập dữ liệu, không lưu dữ liệu ngoài phạm vi cần thiết và không can thiệp game trước khi được đặc tả và kiểm tra.

## 2. API key và secret

- Không commit API key thật, token, mật khẩu, cookie hoặc private key.
- Sử dụng environment variable, secret manager hoặc credential store của OS.
- Dùng `.env.example` làm mẫu; không dùng `.env` trong Git.
- Không in toàn bộ request, headers, authorization hoặc cấu hình bí mật vào log.
- Khi provider trả lỗi xác thực, log mã lỗi và correlation ID, không log payload hoặc secret.
- Nếu bí mật bị lộ, thu hồi/ngừng key cũ, tạo key mới và rà soát lịch sử repository.

## 3. Dữ liệu người dùng

- Văn bản game và bản dịch không được lưu trữ mặc định.
- Không gửi dữ liệu tới provider bên thứ ba cho đến khi người dùng cấu hình và đồng ý.
- Không thu thập dữ liệu nhận diện cá nhân trừ khi có mục đích rõ ràng, thông báo và cơ chế opt-in.
- Giới hạn kích thước request và timeout để tránh xử lý hoặc lưu dữ liệu ngoài mục đích.
- Xóa dữ liệu tạm, cache và buffer chứa văn bản khi kết thúc xử lý hoặc đóng ứng dụng.

## 4. Logging và telemetry

- Chỉ ghi event, request ID, timestamp, thời lượng và mã lỗi.
- Không ghi văn bản nguồn, bản dịch, screenshot, prompt, authorization header hoặc đường dẫn chứa dữ liệu nhạy cảm.
- Tắt telemetry mặc định; mọi telemetry mới cần đồng ý riêng.
- Đặt retention ngắn cho log và cung cấp cơ chế xóa.

## 5. Cấu hình repository

Các loại file sau không được commit:

- `.env`, `.env.local`, `.env.*` trừ `.env.example`.
- Credential, keystore, private key hoặc file cấu hình chứa secret.
- Log, cache, dump bộ nhớ và artifact chứa dữ liệu game.
- Screenshot chứa dữ liệu cá nhân nếu chưa được làm ẩn danh.

## 6. Can thiệp game

Cho đến khi có đặc tả tương thích được phê duyệt:

- Không đọc hoặc ghi memory của tiến trình game.
- Không hook, inject, patch hoặc sửa đổi file/thực thi game.
- Không dùng chức năng capture hoặc overlay mặc định.
- Không mở rộng phạm vi ra tựa game khác khi chưa có compatibility review.
- Chỉ bật tính năng can thiệp sau opt-in và giới hạn trong game đã được kiểm tra.

## 7. Xác nhận release

Trước mỗi release, kiểm tra:

1. Git history và working tree không chứa API key thật.
2. `.gitignore` loại trừ file secret và dữ liệu tạm.
3. Log và adapter không ghi nội dung nhạy cảm.
4. Provider chỉ nhận dữ liệu sau khi người dùng đồng ý.
5. Không có mã can thiệp game ngoài phạm vi đã phê duyệt.
6. Dependency và artifact đã được quét theo quy trình tổ chức.

## 8. Báo cáo lỗ hổng

Không công khai bí mật hoặc dữ liệu nhạy cảm trong issue công khai. Người báo cáo phải mô tả ảnh hưởng, bước tái hiện tối thiểu và môi trường; bí mật được gửi qua kênh riêng mà người maintainers đã xác nhận.

## 9. Phản hồi sự cố

- Thu hồi bí mật bị lộ.
- Rà soát phạm vi truy cập và log.
- Thông báo người dùng nếu dữ liệu cá nhân hoặc bí mật có nguy cơ bị lộ.
- Ghi nhận nguyên nhân gốc và biện pháp phòng ngừa.
