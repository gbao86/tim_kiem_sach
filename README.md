# 📚 Tìm Kiếm Sách (Book Search App) - v0.4.0

[![Flutter](https://img.shields.io/badge/Flutter-3.29.2-blue.svg)](https://flutter.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Powered-orange.svg)](https://firebase.google.com/)
[![Version](https://img.shields.io/badge/Version-0.4.0-green.svg)](#)


**Tìm Kiếm Sách** là một ứng dụng di động đa nền tảng mạnh mẽ, kết hợp giữa hệ sinh thái **Flutter** và **Firebase**. Ứng dụng mang đến trải nghiệm đọc sách "tất cả trong một" nhờ khả năng tổng hợp dữ liệu từ các nguồn lớn cùng hệ thống lọc thể loại thông minh.

---

## 🎥 Video Demo & Preview

Bạn có thể xem các video giới thiệu về ứng dụng tại đây:

👉 **[Xem Video Demo v0.3.1 trên YouTube (Mới nhất)](https://youtu.be/iMgwpAT4PKs)**

👉 **[Xem Video Demo v0.0.1 trên YouTube](https://youtu.be/s3EeOYbCrl0?si=GE2SGLBO_agpzHvt)**

---

## 🚀 Có gì mới ở phiên bản 0.4.0?

*   **🎨 Redesign toàn bộ UI/UX (Warm Paper)**: Phong cách đọc sách hiện đại, nền giấy ấm (`#FAF8F5` / `#121214`), nhấn Cam đất Terracotta, Material 3 phẳng sạch và Shimmer Skeleton loading.
*   **🧭 Điều hướng 4 Tab mới**: **Khám phá**, **Tủ sách** (gộp *Yêu thích* & *Lịch sử*), **Thể loại** (phân nhóm kèm ô lọc nhanh) và **Cá nhân**.
*   **📖 Trình đọc sách nâng cấp**: Hỗ trợ **Immersive Mode**, 3 chế độ giấy đọc (**Sáng / Sepia / Tối**) và tăng giảm cỡ chữ trực tiếp.
*   **📊 Clean Admin Dashboard**: Toàn bộ 4 màn hình quản trị có KPI cards, tìm nhanh người dùng và bộ lọc chip gọn gàng.
*   **🤖 Tự động Release Android**: Tích hợp GitHub Actions tự build `.apk`/`.aab` kèm version và trích xuất release notes trực tiếp từ `CHANGELOG.md`.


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

## 🤝 Hướng Dẫn Cài Đặt & Đóng Góp

Hướng dẫn cài đặt môi trường, cấu hình Firebase / Google Books API, chạy ứng dụng và quy trình đóng góp được tách riêng tại **[CONTRIBUTING.md](./CONTRIBUTING.md)**.

---
## License
Dự án này được phát hành dưới giấy phép [GNU GPL v3](LICENSE).
---
> Phiên bản v0.4.0 mang đến diện mạo Warm Paper hoàn toàn mới, tối ưu trải nghiệm đọc sách và tự động hóa phát hành Android. Cảm ơn bạn đã đồng hành cùng **Tìm Kiếm Sách**!
