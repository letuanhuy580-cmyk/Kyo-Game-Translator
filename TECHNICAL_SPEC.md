# Kyo Game Translator — Technical Specification V1.0

## 1. Nguyên tắc kiến trúc

Hệ thống V1.0 theo mô hình module hóa, phụ thuộc hướng vào interface thay vì implementation cụ thể. Runtime, framework UI và ngôn ngữ chưa được chốt trong repository này; tài liệu không thay thế quyết định công nghệ đã thống nhất.

## 2. Các module dự kiến

| Module | Trách nhiệm | Yêu cầu giao tiếp |
|---|---|---|
| CaptureAdapter | Cung cấp văn bản hoặc metadata đầu vào | Chỉ đọc dữ liệu người dùng đã cấp quyền; không triển khai capture hệ thống trong V1.0 |
| OCRAdapter | Nhận ảnh và trả về văn bản/tọa độ | Interface bất đồng bộ, có timeout và khả năng loại bỏ dữ liệu sau xử lý |
| TranslationAdapter | Gửi văn bản sang provider dịch | Nhận DTO đầu vào; trả về kết quả, mã lỗi hoặc trạng thái không hỗ trợ |
| TranslationPipeline | Tiền xử lý, điều phối và hậu xử lý | Không lưu trữ bí mật hoặc dữ liệu lâu dài |
| Presentation | Hiển thị trạng thái và kết quả | Không truy cập trực tiếp provider hoặc cơ chế capture |
| Configuration | Đọc cấu hình local/env | Không ghi secret, không log giá trị bí mật |
| AuditLogger | Ghi sự kiện tối thiểu | Chỉ ghi metadata, không ghi nội dung người dùng |

## 3. Giao tiếp giữa các thành phần

```text
UI/Manual Input
    -> TranslationPipeline
        -> OCRAdapter (optional)
        -> TranslationAdapter
        -> AuditLogger
    -> Presentation

Configuration
    -> TranslationAdapter
    -> TranslationPipeline
```

- Giao tiếp giữa module bằng DTO và interface có định nghĩa rõ.
- Pipeline không gọi trực tiếp UI hoặc hệ điều hành.
- Adapter phải có timeout, cancellation và giới hạn kích thước đầu vào.
- Provider phải có cơ chế retry có giới hạn; không retry với dữ liệu bí mật trong log.
- Không có module can thiệp game trong source hiện tại.

## 4. DTO tối thiểu

```text
TranslationRequest {
  sourceText: string;
  sourceLanguage: string | null;
  targetLanguage: string;
  requestId: string;
}

TranslationResult {
  translatedText: string;
  provider: string;
  requestId: string;
  status: "success" | "error";
}

AuditEvent {
  requestId: string;
  eventType: string;
  timestamp: string;
  durationMs: number | null;
  errorCode: string | null;
}
```

DTO thực tế phải được triển khai theo ngôn ngữ được chốt; tên field trên chỉ mô tả contract, không phải quyết định schema cuối cùng.

## 5. Cấu hình

Cấu hình không bí mật có thể lưu local. Bí mật đọc bằng environment hoặc secret store. Xem `.env.example` để biết tên biến mẫu.

```text
KYO_TRANSLATION_PROVIDER=
KYO_TRANSLATION_API_KEY=
KYO_TRANSLATION_ENDPOINT=
KYO_TRANSLATION_TIMEOUT_MS=
```

Repository không có giá trị thật cho các biến này. Endpoint và timeout là giá trị cấu hình; API key không được commit.

## 6. Xử lý lỗi

- `INVALID_INPUT`: đầu vào trống hoặc vượt giới hạn.
- `PROVIDER_UNAVAILABLE`: provider không phản hồi hoặc timeout.
- `AUTHENTICATION_FAILED`: xác thực provider thất bại; không in secret.
- `RATE_LIMITED`: provider giới hạn request.
- `CAPTURE_NOT_AVAILABLE`: capture chưa được triển khai hoặc chưa được cấp quyền.
- `GAME_INTERVENTION_NOT_ALLOWED`: can thiệp game bị khóa trong V1.0.

## 7. Kiểm thử

- Unit test cho pipeline, validator và adapter contract.
- Mock provider cho luồng thành công/lỗi/timeout.
- Test bảo mật đảm bảo secret không xuất hiện trong config log hoặc artifact.
- Test dữ liệu quá dài và nội dung không hợp lệ.
- Compatibility test riêng cho từng tựa game trước khi mở capture hoặc overlay.
- Không viết test có thể kích hoạt game hoặc process injection trong vòng đời V1.0.

## 8. Build và release gates

Một release không được phát hành nếu:

1. Có secret thật trong source hoặc artifact.
2. Có module can thiệp game khi chưa có approval tương thích.
3. Có telemetry hoặc gửi dữ liệu ra ngoài chưa được công bố.
4. Không có test bảo mật cơ bản.
5. Tài liệu và implementation không nhất quán.

## 9. Phần chưa hoàn thành

- Chốt ngôn ngữ và framework runtime.
- Định nghĩa schema provider cụ thể.
- Dựng implementation module.
- Thiết lập OCR và capture.
- Thực hiện compatibility matrix cho từng game.
- Triển khai giao diện.
