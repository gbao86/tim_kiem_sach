# 📚 Tìm Kiếm Sách (Book Search App) - Ultimate Edition v2.0.5

[![Flutter](https://img.shields.io/badge/Flutter-3.29.2-blue.svg)](https://flutter.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Powered-orange.svg)](https://firebase.google.com/)
<<<<<<< HEAD
[![Version](https://img.shields.io/badge/Version-0.2.0-green.svg)](#)
=======
[![Version](https://img.shields.io/badge/Version-2.0.5-green.svg)](#)
>>>>>>> 081efe3e5dde307f1e767544f2b3bc9f59341f6c

**Tìm Kiếm Sách** là một ứng dụng di động đa nền tảng mạnh mẽ, kết hợp giữa hệ sinh thái **Flutter** và **Firebase**. Ứng dụng mang đến trải nghiệm đọc sách "tất cả trong một" nhờ khả năng tổng hợp dữ liệu từ các nguồn lớn cùng hệ thống lọc thể loại thông minh.

---

## 🎥 Video Demo & Preview

⚡ Hiện tại ứng dụng đã cập nhật lên phiên bản mới và đã thêm/cải thiện đáng kể chức năng và giao diện, video demo cho phiên bản mới sẽ sớm được cập nhật

Bạn có thể xem video giới thiệu tại đây:

👉 **[Xem Video Demo v1.0.1 trên YouTube](https://youtu.be/s3EeOYbCrl0?si=GE2SGLBO_agpzHvt)**

---

## 🚀 Có gì mới ở phiên bản 2.0.5?

*   **🏷️ Duyệt Thể loại Chuyên sâu (Genre Search)**: 
    *   Hỗ trợ tiền tố `genre:` trong thanh tìm kiếm (Ví dụ: `genre: Tiên Hiệp`).
    *   Tự động ánh xạ thể loại sang danh mục chuẩn của **TruyenFull** và **Mê Truyện Chữ**.
*   **📚 Hệ thống 55+ Thể loại**: Mở rộng kho tàng khám phá với đầy đủ các ngách truyện (Mạt thế, Hệ thống, Điền văn, Ngôn tình ngược/sủng...).
*   **🎨 Giao diện Khám phá Hiện đại**: 
    *   Trang chủ Grid 4 cột với màu sắc Pastel sinh động.
    *   BottomSheet "Xem tất cả" với bố cục `Wrap` thông minh, tối ưu cho mọi kích thước màn hình.
*   **⚡ Tối ưu Trải nghiệm (UX)**: 
    *   **Persistent Bottom Bar**: Thao tác "Đọc ngay" và "Yêu thích" luôn sẵn sàng mà không cần cuộn trang.
    *   **Clean Code**: Loại bỏ hoàn toàn các cảnh báo mã nguồn, tối ưu hóa bộ cào dữ liệu (Scraper) để lấy danh mục chính xác 100%.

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
├── api/          # Google Books, TruyenFull, Metruyenchu
├── models/       # Book, User, Analytics models
├── screens/      # Home, SearchResults, Reader, Admin panels
├── services/     # Firebase & Database logic
└── widgets/      # BookCard, CategoryBar, CustomSearchBar
```

---

## 📜 Nhật Ký Thay Đổi (Changelog)

Xem chi tiết lịch sử cập nhật tại file **[CHANGELOG.md](./CHANGELOG.md)**.

---

## 🚀 Hướng Dẫn Chạy App

1. **Cài đặt dependencies**: `flutter pub get`
2. **Cấu hình Firebase**: Thêm `google-services.json` vào `android/app/`.
3. **Run**: `flutter run`

---
## License
Dự án này được phát hành dưới giấy phép [GNU GPL v3](LICENSE).
---
> Phiên bản v2.0.5 mang đến sự lột xác về khả năng tìm kiếm và trải nghiệm người dùng. Cảm ơn bạn đã đồng hành cùng **Tìm Kiếm Sách**!
