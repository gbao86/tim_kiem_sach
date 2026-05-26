# 📚 Tìm Kiếm Sách (Book Search App) - Ultimate Edition v0.3.1

[![Flutter](https://img.shields.io/badge/Flutter-3.29.2-blue.svg)](https://flutter.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Powered-orange.svg)](https://firebase.google.com/)
[![Version](https://img.shields.io/badge/Version-0.3.1-green.svg)](#)


**Tìm Kiếm Sách** là một ứng dụng di động đa nền tảng mạnh mẽ, kết hợp giữa hệ sinh thái **Flutter** và **Firebase**. Ứng dụng mang đến trải nghiệm đọc sách "tất cả trong một" nhờ khả năng tổng hợp dữ liệu từ các nguồn lớn cùng hệ thống lọc thể loại thông minh.

---

## 🎥 Video Demo & Preview

⚡ Hiện tại ứng dụng đã cập nhật lên phiên bản mới và đã thêm/cải thiện đáng kể chức năng và giao diện, video demo cho phiên bản mới sẽ sớm được cập nhật

Bạn có thể xem video giới thiệu tại đây:

👉 **[Xem Video Demo v0.0.1 trên YouTube](https://youtu.be/s3EeOYbCrl0?si=GE2SGLBO_agpzHvt)**

---

## 🚀 Có gì mới ở phiên bản 0.3.1?

*   **💎 Giao diện UI/UX Slate-Indigo Premium**: Thiết kế lại toàn bộ app (Lịch sử tìm kiếm, Thống kê, Gửi thông báo, Quản lý user) với phong cách kính mờ (glassmorphism), đốm sáng gradient nền mượt mà, các huy hiệu pill badges bo góc tròn, và modal hộp thoại kính mờ đồng bộ.
*   **⚙️ Nâng cấp & Sửa lỗi Admin Screens**: Sửa lỗi biên dịch fl_chart và theme_provider trong các màn hình admin, hiển thị tooltip mờ khi chạm, vẽ Line Chart lượng tìm kiếm dạng sóng gradient uốn lượn, và tích hợp CachedNetworkImage hiển thị ảnh bìa.
*   **⚡ Tối ưu hóa Tốc độ Tìm kiếm**: Loại bỏ nguồn Mê Truyện Chữ đã đóng cửa vĩnh viễn, giúp giảm thời gian tải kết quả tìm kiếm đa nguồn xuống dưới 2 giây (nhanh gấp 4 lần).
*   **🔑 Fix lỗi Google Books API**: Tích hợp API Key và cơ chế tải khóa động từ Firestore, giải quyết dứt điểm lỗi quota/chặn API.
*   **🏷️ Sửa lỗi Tìm kiếm Thể loại**: Cập nhật scraper sang tên miền mới `truyenfullmoi.com` và bộ chọn HTML tương ứng, tự động ánh xạ chính xác các thể loại và danh sách đặc biệt để tránh lỗi 404.
*   **📖 Đầy đủ Ảnh bìa & Tác giả**: Tự động lấy ảnh bìa và tác giả thực tế từ trang chi tiết cho các truyện cào từ TruyenFull.


---

## ✨ Tính Năng Cốt Lõi

### 👤 Dành Cho Người Dùng (Users)
*   **🔍 Hybrid Search Engine**: Tìm kiếm đồng thời sách giấy (Google Books) và truyện chữ (TruyenFull, Mê Truyện Chữ).
*   **📖 In-app Reader Pro**:
    *   **Smart Ad-Blocker**: Chặn sạch quảng cáo popup, shopee overlay... bằng công nghệ `MutationObserver`.
    *   **Auto Dark Mode**: Đảo màu trang web đồng bộ với giao diện ứng dụng.
    *   **Pinch-to-zoom**: Hỗ trợ thu phóng mượt mà.
*   **❤️ Đồng bộ đám mây**: Lưu yêu thích và lịch sử tìm kiếm qua Firebase Firestore.

### 🛡️ Dành Cho Quản Trị Viên (Admins)
*   **📊 Dashboard Thống kê**: Biểu đồ phân tích lưu lượng và xu hướng đọc sách (`fl_chart`).
*   **👥 Quản lý User**: Phân quyền Admin/User và quản lý tài khoản chuyên sâu (Lọc theo A-Z, Ngày tạo, Quyền hạn).

---

## 🛠️ Công Nghệ Sử Dụng

| Thành phần       | Công nghệ / Thư viện                             |
|:-----------------|:-------------------------------------------------|
| **Framework**    | Flutter (SDK >=3.0.0)                            |
| **API/Scraping** | Google Books, TruyenFull, Metruyenchu            |
| **Backend**      | Firebase (Auth, Firestore, Messaging, Functions) |
| **Networking**   | `http`, `html` (Web Scraping), `webview_flutter` |

---

## 📂 Cấu Trúc Thư Mục

```text
lib/
├── api/          # Các bộ cào dữ liệu Google Books & TruyenFull Scrapers
├── models/       # Book, UserModel, FavoriteBook, SearchHistory, Analytics models
├── screens/      # Home, SearchResults, BookDetail, Settings, History, Admin panels
├── services/     # Firebase Auth, Cloud Firestore & Database logic
├── utils/        # ThemeProvider, Constants
├── widgets/      # BookCard, SearchBar, LoadingIndicator
└── main.dart     # Điểm khởi chạy chính của ứng dụng (App Entrypoint)
```

---

## 📜 Nhật Ký Thay Đổi (Changelog)

Xem chi tiết lịch sử cập nhật tại file **[CHANGELOG.md](./CHANGELOG.md)**.

---

## 🚀 Hướng Dẫn Chạy App

1. **Cài đặt dependencies**: `flutter pub get`
2. **Cấu hình Firebase**: Thêm `google-services.json` vào `android/app/`.
3. **Cấu hình Google Books API Key** (Không bắt buộc, nhưng khuyến nghị):
   - **Cách 1 (Local .env - Khuyên dùng khi phát triển)**: Tạo file `.env` ở thư mục gốc của dự án dựa trên file `.env.example` và điền key của bạn:
     ```text
     GOOGLE_BOOKS_API_KEY=YOUR_API_KEY
     ```
     *(Lưu ý: File `.env` đã được tự động thêm vào `.gitignore` để tránh rò rỉ bảo mật)*
   - **Cách 2 (Dynamic)**: Cấu hình tài liệu trong Cloud Firestore tại `configs/google_books` với trường `api_key`.
   - **Cách 3 (Compile-time)**: Chạy/Build app kèm tham số định nghĩa môi trường:
     ```bash
     flutter run --dart-define=GOOGLE_BOOKS_API_KEY=YOUR_API_KEY
     ```
4. **Run**: `flutter run`

---
## License
Dự án này được phát hành dưới giấy phép [GNU GPL v3](LICENSE).
---
> Phiên bản v0.3.1 mang đến sự lột xác về khả năng tìm kiếm và trải nghiệm người dùng. Cảm ơn bạn đã đồng hành cùng **Tìm Kiếm Sách**!
