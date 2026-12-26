# Tiếp quản ZhinMusic V18

Trao đổi bằng tiếng Việt. Người dùng muốn tiếp tục chỉnh sửa ZhinMusic trực tiếp trong trình phát gốc YouTube Music trên iOS. Giữ thương hiệu ZhinMusic và biểu tượng Z. Mục tiêu phát hành là một IPA duy nhất có các chế độ bật tắt trong ứng dụng. Không cần viết lại thành ứng dụng nghe nhạc riêng.

## Bắt đầu từ đâu

1. Đọc README.md và ZhinOne/ci/Fixture.m. Ứng dụng kiểm thử dùng dữ liệu mẫu.
2. Chạy `make check` từ thư mục gốc. Trên macOS có Xcode 26 và iPhone Simulator, chạy `make test` trước và sau khi sửa. Khi không có môi trường iOS, báo rõ bước chưa chạy.
3. Phân biệt yêu cầu người dùng mới nhất với ghi chú lịch sử. Không coi phần giao diện mô phỏng là bằng chứng đã chạy trong ứng dụng thật. Khi cần thay thiết kế, cho người dùng xem trước. Khi thay chức năng, kiểm tra tác dụng tại đúng view hoặc trạng thái phát.
4. Giao lại mã chỉnh sửa được và tóm tắt chính xác thay đổi, kiểm thử, giới hạn. Không tự công khai kho hay tải ứng dụng nền, dữ liệu riêng, chứng chỉ lên CI.

## Bản đồ mã nguồn trong ZhinOne

| Tệp | Trách nhiệm |
| --- | --- |
| Tweak.x, ZM.h | Khởi tạo và khai báo dùng chung. Script CI hiện chuyển riêng dòng %ctor sang constructor Objective-C. Nếu dùng thêm cú pháp Logos, cần thay cách tiền xử lý trong CI. |
| Engine.m | Chọn cửa sổ, lọc view, kiểm tra callback layout, lưu và hoàn nguyên trạng thái. Xem ZMStart, bindLayouts, ZMRefresh, walk, apply, undo. |
| Themes/Glass.m | Dùng UIGlassEffect khi khả dụng, dùng vật liệu mờ trên hệ cũ. |
| Themes/Design.m, Themes/Palette.inc | Bề mặt, màu, bo góc và 24 bảng màu Studio. Mặc định Vịnh đêm ở chỉ số 12. |
| Menu.m, Preferences.m | Menu giữ hai ngón 0,8 giây, hai công tắc độc lập, cài đặt theo chế độ, lưu NSUserDefaults. |
| Features.m | Lịch sử, thống kê, yêu thích, hẹn giờ ngủ, màu theo bìa, sao lưu. Dữ liệu chỉ nằm trên máy. |
| Lyrics.m | Nhận diện vùng ảnh, lấy metadata và thời gian, đọc LRC, tìm lời, chọn dòng, quản lý bảng lời và nút mở. |
| ci/Fixture.m | Ứng dụng UIKit tái tạo các lớp phục vụ thử nghiệm. Không đưa Fixture vào dylib thiết bị. |
| ci/build.sh, Makefile, control, ZhinMusic.plist | Build Xcode và cấu hình Theos. Nếu thêm tệp triển khai, đồng bộ cả hai đường build. |

## Điều cần giữ

- Phạm vi của mô-đun là giao diện và hiển thị lời. Không đổi quảng cáo, Premium, tài khoản, đăng nhập, mạng gốc hoặc đường âm thanh. EQ và crossfade không nằm trong mã V18 này.
- Không đoán tên lớp. Chỉ dùng lớp và selector đã có bằng chứng, kiểm tra lại kiểu trả về và tham số khi chạy, bỏ qua nếu không khớp. Bảo đảm đổi theme không chồng lớp, che nội dung, cản chạm hoặc làm mất giao diện gốc.
- Bảng lời gắn vào vùng bìa khi có vị trí phù hợp. Đường dự phòng là giữ hai ngón và chọn Lời theo nhạc. Đây là bảng bổ sung, tab lời gốc vẫn được giữ. Bộ phân tích đọc LRC có thời gian. LRCLIB chỉ bật sau khi người dùng đồng ý và hoạt động khi bảng lời mở. Ưu tiên LRC đã nhập. Dùng dữ liệu giả lập cho bài kiểm thử.
- Hạn chế hiệu ứng theo cài đặt trợ năng và tiết kiệm pin. Khi không tìm thấy thời gian hoặc lời khớp, giữ thông báo rõ ràng.

## Việc cần xác minh trên iPhone

Bản V18 gốc đã qua 91 dòng kiểm tra OK trên ứng dụng kiểm thử iPhone 17 Pro Simulator iOS 26.5 với Xcode 26.6. Chưa có kết quả kiểm chứng trực tiếp trên thiết bị thật hoặc tra cứu LRCLIB trực tuyến. Thông tin full player chủ yếu lấy từ metadata. Khi nhận phản hồi hãy ưu tiên các tình huống sau.

- Mở Trang chủ, chuyển tab, cuộn và thu phóng trình phát. Kiểm tra nội dung gốc không bị phủ, chỉ có một nút Lời và các nút phát vẫn nhận đúng một thao tác.
- Nhập LRC cho bài đang phát. Thử tạm dừng, tua tới và lùi, đổi bài nhanh, đổi giữa mini và toàn màn hình. Kiểm tra kết quả bài cũ không xuất hiện trên bài mới.
- Với tra cứu tự động, kiểm tra trường hợp mạng lỗi, bài có nhiều nghệ sĩ, khác thời lượng, bản live và không có lời. Tắt tra cứu rồi mở lại.
- Kiểm tra tên bài và nghệ sĩ trùng nhau ở hai bản thu. Khóa lưu LRC hiện dựa trên tên bài và nghệ sĩ, nên hai bản có thể dùng chung lời.
- Thử tắt cả hai công tắc và bật lại. Kiểm tra menu, lựa chọn màu, trợ năng, xoay màn hình và đóng mở ứng dụng.

Tên lớp ZM17 được giữ để tương thích với mã V18. Tệp ZhinOne/control ghi phiên bản mô-đun.
