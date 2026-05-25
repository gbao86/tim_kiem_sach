# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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
