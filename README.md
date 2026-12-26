# ZhinMusic V20

Mô-đun giao diện và lời bài hát theo thời gian cho trình phát YouTube Music trên iOS. Viết bằng Objective-C và UIKit, có điểm vào Logos cho Theos. Bản mục tiêu là YouTube Music 9.45.2 trên iOS 17 trở lên.

## Tính năng

- Giữ hai ngón khoảng 0,8 giây để mở tuỳ chỉnh. Có thể kết hợp Liquid Glass và 24 bảng màu Studio hoặc tắt cả hai. Mặc định là Vịnh đêm.
- Kính dùng UIGlassEffect trên iOS 26 khi khả dụng. Hệ cũ dùng vật liệu mờ. Hiệu ứng tôn trọng cài đặt trợ năng và chế độ nguồn điện thấp.
- Chạm Lời trên ảnh bìa hoặc mở Lời theo nhạc trong menu. Dòng đang hát bám theo thời gian từ trình phát.
- Nhập tệp LRC UTF-8 hoặc bật tra cứu LRCLIB. Tra cứu mặc định tắt. Khi bật và mở bảng lời, ứng dụng có thể gửi tên bài và nghệ sĩ tới LRCLIB. Tệp LRC đã nhập được ưu tiên.

Thêm ở V20: hẹn giờ ngủ, lịch sử nghe và thống kê, danh sách yêu thích trên máy, màu theo ảnh bìa, tìm lời thủ công, chỉnh lệch lời, phiên âm, chia sẻ câu hát, sao lưu và khôi phục.

## Bắt đầu phát triển

Đọc [CLAUDE.md](CLAUDE.md) để xem cấu trúc mã và danh sách kiểm thử. Mở thư mục kho bằng trình soạn thảo hoặc dùng ZhinMusic.xcworkspace để duyệt mã trên Mac. Các lệnh dưới đây chạy từ thư mục gốc.

| Lệnh | Yêu cầu và kết quả |
| --- | --- |
| `make check` | Python 3, Bash và Make. Kiểm tra cấu trúc tệp và cú pháp script. |
| `make device` | macOS, Xcode 26 và iOS SDK. Build dylib arm64 ký ad hoc. |
| `make test` | Thêm iPhone Simulator và Python 3. Build mô-đun và chạy ứng dụng kiểm thử riêng. |

Đầu ra nằm trong `ZhinOne/build/Unified/`. Workspace dùng để duyệt mã. Build bằng Terminal. Nếu có Theos, có thể dùng `cd ZhinOne && make clean package FINALPACKAGE=1`.

Ứng dụng kiểm thử tạo dữ liệu mẫu để kiểm tra bố cục, chuyển giao diện và đồng bộ thời gian. Vẫn cần xác minh trên thiết bị thật và thử tra cứu trực tuyến. Các bản ứng dụng khác có thể thay đổi cấu trúc view.

Kho chỉ chứa mã ZhinMusic, cấu hình build và hướng dẫn phát triển. Không kèm ứng dụng nền, IPA, chứng chỉ ký hoặc thư viện đã biên dịch. Đây là dự án độc lập với YouTube và Google.
