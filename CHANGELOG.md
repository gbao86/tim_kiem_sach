# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.4.0] - 2026-12-04

### 🎨 Thiết Kế Lại Toàn Bộ Giao Diện (Warm Paper – Modern Editorial Reading)
- **Design System Material 3 thống nhất**: Áp dụng bảng màu Warm Paper (`#FAF8F5` / `#121214`) cùng màu nhấn Cam đất Terracotta (`#C85A32` / `#E07A52`), loại bỏ hoàn toàn AppBar gradient, nền kính mờ glassmorphism và đốm sáng nền rườm rà.
- **Điều hướng 4 tab mới**: Nâng cấp `MainScreen` lên Material 3 `NavigationBar` gồm 4 tab: **Khám phá**, **Tủ sách** (`LibraryScreen` gộp *Yêu thích* & *Lịch sử*), **Thể loại** (`CategoriesScreen` phân nhóm khoa học có ô lọc nhanh), và **Cá nhân**.
- **Trải nghiệm cốt lõi nâng cao**:
  - `HomeScreen`: Lời chào theo khung giờ, avatar thật, nút chuyển nhanh Sáng/Tối, thanh thể loại cuộn ngang 1 tông màu, kệ sách bìa 2:3 kèm **Shimmer Skeleton** loading và bộ sưu tập chọn lọc.
  - `SearchResultsScreen`: Ô tìm kiếm trực tiếp ngay trên AppBar, lọc theo nguồn (*Tất cả / Google Books / Truyện Chữ*) + thể loại, và nút chuyển đổi **Danh sách / Lưới 2 cột**.
  - `BookDetailScreen`: Bố cục Editorial với bìa sách nổi khối giữa trang, thanh thông số ngang tối giản, mô tả *Xem thêm / Thu gọn* và chip thể loại bấm tìm nhanh.
  - `BookReaderScreen`: Thêm **Immersive Mode** (ẩn/hiện thanh công cụ đọc), 3 chế độ giấy đọc (**Sáng / Sepia giấy vàng / Tối**) và nút tăng giảm cỡ chữ (`A-` / `A+`).
  - `LoginScreen` & `SettingsScreen`: Đồng bộ hoàn toàn Light & Dark Mode theo Warm Paper.
  - **Admin Dashboard**: Chuyển toàn bộ 4 màn hình quản trị sang phong cách Clean Dashboard có KPI cards, ô tìm nhanh người dùng, bộ lọc chip và Material 3 dialogs.

### 🚀 CI/CD & Tự Động Hóa (GitHub Actions)
- Thêm workflow `.github/workflows/release-android.yml` tự động chạy test, build 3 bản APK (`TimKiemSach_v<version>_arm64-v8a.apk`, `TimKiemSach_v<version>_armeabi-v7a.apk`, `TimKiemSach_v<version>_universal.apk`) và tạo GitHub Release với nội dung tự trích xuất từ `CHANGELOG.md`.

---

## [0.3.2] - 2026-12-04

### 🛡️ Bảo mật & Cloud Functions (Security & Backend)
- **Xác thực quyền Admin khi gửi thông báo**: Cập nhật Cloud Function `sendNotificationToAllUsers` trong `functions/index.js` để đồng bộ tên với `AdminService`, bắt buộc đăng nhập và kiểm tra `role === "admin"` trên Firestore trước khi gửi FCM.
- **Sửa lỗi đếm đúp & múi giờ trong `aggregateDailyTraffic`**: Bỏ qua các bản ghi tổng hợp (`aggregated_traffic`, `aggregated_search`) tránh tự kích hoạt lặp, chuẩn hóa ngày theo UTC và parse timestamp an toàn.
- **Tránh trùng Document ID tiếng Việt**: Dùng SHA-256 hash cho `AGG_SEARCH_*` trong `aggregateSearchQueries`.

### 🛠 Sửa lỗi Logic & Hiệu năng (Fixed)
- **Admin Screens**:
  - Sửa crash `DropdownButton` khi kéo làm mới (override `==`/`hashCode` theo `uid` cho `UserModel`) và sửa crash `RangeError` khi `displayName` rỗng ở `AdminAnalyticsScreen`.
  - Bỏ `AuthService()` cục bộ và `FutureBuilder` trong `build()` của `AdminUserManagementScreen`; chặn admin tự hạ quyền/tự xóa chính mình; chống bấm đúp & lỗi context khi đóng dialog.
  - Sửa lỗi lọc chi tiết lưu lượng theo Tháng/Năm, thêm kiểm tra `mounted` sau `await`, sửa Pull-to-Refresh và trục `LineChart` ở `AdminTrafficScreen`.
  - Thêm trạng thái `_isCheckingAdmin` tránh nháy màn hình "Từ Chối Truy Cập" ở `AdminAnalyticsScreen` và `AdminNotificationScreen`.
- **User Screens & Services**:
  - Sửa lỗi `AnimatedBuilder` tái tạo Firestore `StreamBuilder` trên từng frame ở `HistoryScreen`; thêm `await` + `try/catch` khi xóa lịch sử.
  - Sửa rò rỉ `StreamSubscription`, treo `isRoleReady` khi offline, lỗi `signOut()` và ghi trùng Firestore trong `AuthService`; không khóa toàn màn hình `SettingsScreen` khi chờ role và thêm xác nhận đăng xuất.
  - Sửa `main.dart` bọc `try/catch` cho `subscribeToTopic` tránh chặn khởi động app.
  - Sửa nút `"Quay lại sau"` ở `LoginScreen` (dùng `Navigator.pop` thay vì thoát app), bổ sung map mã lỗi Firebase Auth mới.
  - Sửa `setState` sau `dispose` và lỗi nuốt exception API ở `SearchResultsScreen`, khử trùng lặp sách theo `id`.
  - Chống race condition tạo trùng sách yêu thích ở `BookDetailScreen`; bỏ `FutureBuilder` trong `build()` và chặn nút Back đóng dialog tải ở `FavoriteBooksScreen`.
  - Sửa lỗi `AdminService` (`getTrafficAnalytics` sai thứ tự, null-safe), chia batch ≤ 450 khi xóa toàn bộ lịch sử ở `DatabaseService`, sửa typo slug `the-loai/nu-phu` & resolve URL tương đối ở scrapers, và parse null-safe cho toàn bộ Models.

### 🎨 Cải tiến UI/UX & Kiểm thử (UI/UX & Tests)
- **BookReaderScreen**: Sửa lỗi AppBar và 2 nút chuyển trang bị "tàng hình" ở Light Mode, khôi phục `SafeArea`, chống tràn màn hình nhỏ, giữ nguyên màu ảnh ở Dark Mode, thu hẹp bộ chặn quảng cáo (không ẩn iframe trình đọc nhúng) và thêm giao diện báo lỗi/tải lại.
- **HomeScreen & Widgets**: Sửa lỗi hiển thị `"Chào, null"` và tràn ngang header, thêm xử lý lỗi + nút thử lại cho gợi ý sách, cải thiện tương phản Dark Mode cho lưới thể loại, `BottomNavigation`, `CustomSearchBar`, `BookCard`, và hiển thị `message` trong `LoadingIndicator`.
- **Tests & Docs**: Thay thế `test/widget_test.dart` bằng bộ 6 unit/widget test cho models & widgets; bổ sung [CONTRIBUTING.md](./CONTRIBUTING.md) tách riêng hướng dẫn cài đặt & đóng góp khỏi `README.md`.

---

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
