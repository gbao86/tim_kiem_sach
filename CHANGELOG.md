# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.1] - 2026-05-26

### ✨ Thêm mới & Cải tiến (Added & Improved)
- **Nâng cấp giao diện người dùng (UI/UX) Slate-Indigo Premium**:
  - **Màn hình Lịch sử Tìm kiếm (`history_screen.dart`)**: Thiết kế đốm sáng gradient huyền ảo phía dưới nền, thẻ kính mờ glassmorphism và các huy hiệu pill badges hiển thị mốc thời gian và kết quả tìm kiếm trực quan.
  - **Màn hình Thống kê Admin (`admin_analytics_screen.dart`)**: Biểu đồ fl_chart được đổi màu chuyển sắc cao cấp, bổ sung tooltip mờ khi chạm, dropdown người dùng bo tròn có shadow nổi, và phần chi tiết người dùng dạng Profile Avatar phát sáng.
  - **Màn hình Gửi thông báo (`admin_notification_screen.dart`)**: Đưa form nhập liệu vào hộp kính mờ co giãn, bo góc input mềm mại và nút gửi Gradient Blue-Indigo phát sáng neon.
  - **Màn hình Thống kê lưu lượng (`admin_traffic_screen.dart`)**: Biểu đồ đường Line Chart dạng sóng uốn lượn có gradient tô bóng dưới, hiển thị danh sách sách yêu thích lấy từ CachedNetworkImage bo góc đổ bóng nổi khối.
  - **Màn hình Quản lý thành viên (`admin_user_management_screen.dart`)**: Cải tiến thẻ người dùng gọn gàng, chip phân quyền màu sắc tươi sáng, nút Shield và Trash dạng icon tròn mờ thanh lịch, và bộ chọn Radio phân quyền dạng thẻ.
- **Hộp thoại kính mờ đồng bộ**: Toàn bộ các Dialog thao tác của admin (xóa user, cập nhật quyền, chi tiết lượng tìm kiếm) được cách điệu thành hộp kính mờ bo góc 24px sang trọng.

### 🛠 Sửa lỗi (Fixed)
- Sửa lỗi biên dịch do thiếu import `theme_provider.dart` trong `admin_analytics_screen.dart`.
- Thay thế hằng số màu `Colors.white75` không được Flutter hỗ trợ mặc định thành `Colors.white70` trong `admin_analytics_screen.dart` và `admin_user_management_screen.dart`.
- Sửa lỗi biên dịch `curveMode` và `CurveMode` không tồn tại trong phiên bản `fl_chart` của dự án bằng cách loại bỏ và sử dụng `isCurved: true` tối ưu.
- Gỡ bỏ import `constants.dart` không sử dụng trong `admin_notification_screen.dart`.
- **Bảo mật**: Khắc phục cảnh báo rò rỉ bảo mật bằng cách loại bỏ Google API Key cứng trong mã nguồn, chuyển sang đọc thông minh từ file môi trường cục bộ `.env` (được bảo mật trong `.gitignore`), Cloud Firestore động, hoặc `--dart-define` lúc biên dịch.

---

## [0.3.0] - 2026-05-26


### ✨ Thêm mới & Cải tiến (Added & Improved)
- **Tối ưu hóa đa nguồn**: Loại bỏ scraper Mê Truyện Chữ (đã ngừng hoạt động vĩnh viễn), giảm thời gian tải trang kết quả tìm kiếm từ 8 giây xuống dưới 2 giây.
- **Tích hợp API Key cho Google Books**: Hỗ trợ nạp API Key của Google Books động từ Firestore hoặc fallback từ Constants, giải quyết dứt điểm lỗi Quota Exceeded (429) và Permission Denied (403).
- **Tự động cào chi tiết truyện**: Tích hợp cào Ảnh bìa truyện và Tên tác giả thực tế trực tiếp từ trang chi tiết của TruyenFull thay vì hiển thị "Đang cập nhật" hoặc để trống.

### 🛠 Sửa lỗi (Fixed)
- **Sửa lỗi Tìm kiếm Thể loại**: Cập nhật scraper sang tên miền mới đang hoạt động của TruyenFull (`truyenfullmoi.com`) và chỉnh sửa các bộ chọn HTML tương ứng để cào đúng truyện.
- **Định tuyến danh sách & thể loại**: Tự động phát hiện và ánh xạ các danh sách đặc biệt (Truyện Hot, Truyện Mới, Truyện Full) sang `/danh-sach/` và các thể loại sang `/the-loai/` để tránh lỗi 404 từ máy chủ TruyenFull.

---

## [0.2.0] - 2026-03-29

### ✨ Thêm mới (Added)
- **Hệ thống thể loại khổng lồ:** Mở rộng lên hơn **55+ thể loại** đầy đủ (Truyện tranh, Tiên Hiệp, Ngôn Tình Ngược/Sủng, Mạt Thế, Cung Đấu, Điền Văn...).
- **Tìm kiếm theo Thể loại chuyên sâu (Genre Search):** 
  - Hỗ trợ tiền tố `genre:` trong thanh tìm kiếm (Ví dụ: `genre: Tiên Hiệp`).
  - Tự động ánh xạ thể loại sang URL danh mục chuẩn của **TruyenFull** và **Mê Truyện Chữ** thay vì tìm kiếm từ khóa thông thường.
- **Giao diện khám phá tối ưu:** 
  - Trang chủ chuyển sang giao diện Grid 4 cột hiện đại với màu sắc Pastel và icon định danh.
  - Nút "Xem tất cả" mở rộng qua BottomSheet với bố cục `Wrap` thông minh, co giãn linh hoạt.
- **Trải nghiệm người dùng (UX):** 
  - Chuyển nút "Bắt đầu đọc" và "Yêu thích" xuống **Persistent Bottom Bar** trong màn hình chi tiết.
  - Thêm nút "Làm mới" (Refresh) và tính năng nhấn trực tiếp vào sách trong phần Gợi ý hôm nay.

### 🛡️ Bảo mật & Hệ thống (Security & Core)
- **Loại bỏ nguồn Open Library:** Gỡ bỏ hoàn toàn tích hợp Open Library do hạn chế về bản quyền và khả năng truy cập nội dung miễn phí không ổn định.
- **Chặn quảng cáo Pro Max V5:** Nâng cấp bộ lọc Javascript sử dụng `MutationObserver` để tiêu diệt quảng cáo động ngay khi xuất hiện.
- **Tối ưu Reader:** Ép Google Books sử dụng trình xem nhúng (Embedded Viewer) chuẩn quốc tế, loại bỏ thanh menu dư thừa.
- **Bảo mật API Key:** Ẩn thành công Google API Key vào `local.properties`.

### 🛠 Sửa lỗi (Fixed)
- **Hiệu năng & Semantics:** Khắc phục triệt để lỗi `!semantics.parentDataDirty` trên Trang chủ bằng cách cố định tỷ lệ `childAspectRatio` và bổ sung hàm `dispose()` chuẩn xác.
- **Nghiệp vụ tìm kiếm:** Sửa lỗi tìm kiếm theo thể loại bị sai lệch dữ liệu; cập nhật bộ cào để lấy đúng danh mục sách ngay từ trang kết quả.
- **Lỗi hiển thị:** Khắc phục lỗi `RenderFlex overflow` trên các thiết bị màn hình nhỏ.
- **Cảnh báo mã nguồn:** Loại bỏ hoàn toàn các cảnh báo `unused_field`, `unnecessary_non_null_assertion` và `invalid_null_aware_operator`.

---

## [0.1.1] - 2026-03-28

### ✨ Thêm mới (Added)
- **Đa nguồn dữ liệu cực lớn:** Tích hợp thêm **Open Library API** và **Mê Truyện Chữ Scraper**.
- **Hệ thống lọc thể loại thông minh:** 
  - Thêm thanh lọc (Filter Bar) với 27 thể loại phổ biến.
  - Tự động ánh xạ từ khóa tiếng Anh (`subject:searchKey`) khi tìm kiếm trên Google Books.
- **Giao diện thẻ thể loại (Category Cards):** Thiết kế lại phần khám phá tại Trang chủ với màu sắc riêng biệt.

### 🛠 Sửa lỗi (Fixed)
- **Xử lý phân trang đa nguồn:** Khắc phục lỗi biến trạng thái `_metruyenExhausted` giúp luồng tải thêm hoạt động chính xác.
- **Tính ổn định:** Cải thiện cơ chế `Future.wait` để app không bị treo khi API timeout.

---
## [0.1.0] - 2026-03-27

### ✨ Thêm mới (Added)
- **Phân trang kết quả tìm kiếm:** Màn `SearchResultsScreen` hỗ trợ Infinite Scroll (tải trước 30, mỗi lần thêm 15 kết quả).
- **Hằng số hệ thống:** Thêm cấu hình batch size trong `Constants`.

### 🛠 Sửa lỗi (Fixed)
- **Đăng nhập / điều hướng:** Sửa luồng điều hướng sau khi đăng nhập/đăng xuất để đảm bảo trạng thái `AuthWrapper` luôn đúng.
- **Auth Service:** Cache vai trò người dùng từ Firestore để tăng tốc độ phản hồi giao diện.

---
## [0.0.4] - 2026-03-26

### ✨ Thêm mới (Added)
- **Hệ thống xác thực:** Tích hợp đăng nhập Email/Mật khẩu.
- **Bộ lọc người dùng:** Sắp xếp danh sách User theo A-Z, Ngày tạo và Quyền hạn.

---

## [0.0.3] - 2026-03-25

### Added
- **Multi-source Search**: Tích hợp bộ cào dữ liệu **TruyenFull Scraper**.
- **In-app Reader Pro**: Trình đọc sách tràn viền, hỗ trợ Dark Mode và Ad-blocker.

---

## [0.0.2] - 2025-05-24

### Added
- Cập nhật chức năng thống kê nâng cao và biểu đồ phân tích dữ liệu (`fl_chart`).

---

## [0.0.1] - 2025-05-22

### Added
- Khởi tạo các tính năng quản trị cốt lõi (Thống kê, Thông báo, Quản lý người dùng).
- Tích hợp **Firebase Functions** xử lý logic backend.
