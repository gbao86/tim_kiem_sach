# Hướng Dẫn Cài Đặt & Đóng Góp (Contributing)

Cảm ơn bạn đã quan tâm và muốn đóng góp cho **Tìm Kiếm Sách (Book Search App)**! Tài liệu này hướng dẫn cách thiết lập môi trường phát triển, chạy dự án cục bộ, deploy Firebase Functions và quy trình gửi Pull Request.

---

## 1. Yêu Cầu Môi Trường

- **Flutter SDK**: `>= 3.0.0` (khuyến nghị `3.29.x`)
- **Dart SDK**: `>= 3.0.0 < 4.0.0`
- **Node.js**: `20` hoặc `22` (nếu làm việc với Firebase Cloud Functions)
- **Firebase CLI**: `npm install -g firebase-tools` (tùy chọn, dùng để deploy Functions)

---

## 2. Hướng Dẫn Cài Đặt & Chạy Ứng Dụng

1. **Clone repository**
   ```bash
   git clone https://github.com/<your-username>/tim_kiem_sach.git
   cd tim_kiem_sach
   ```

2. **Cài đặt dependencies**
   ```bash
   flutter pub get
   ```

3. **Cấu hình Firebase**
   - Thêm file `google-services.json` vào thư mục `android/app/`.
   - *(Nếu build cho iOS/macOS)* Thêm file `GoogleService-Info.plist` vào thư mục runner tương ứng.

4. **Cấu hình Google Books API Key** *(Không bắt buộc, nhưng khuyến nghị để tránh giới hạn quota)*
   - **Cách 1 (Local `.env` – Khuyên dùng khi phát triển):** Tạo file `.env` ở thư mục gốc của dự án dựa trên `.env.example` và điền key của bạn:
     ```env
     GOOGLE_BOOKS_API_KEY=YOUR_API_KEY
     ```
     *(File `.env` đã được đưa vào `.gitignore` để tránh rò rỉ bảo mật.)*
   - **Cách 2 (Dynamic qua Firestore):** Tạo document `configs/google_books` trên Cloud Firestore với trường `api_key`.
   - **Cách 3 (Compile-time):** Truyền biến môi trường khi chạy/build:
     ```bash
     flutter run --dart-define=GOOGLE_BOOKS_API_KEY=YOUR_API_KEY
     ```

5. **Chạy ứng dụng**
   ```bash
   flutter run
   ```

---

## 3. Làm Việc Với Firebase Cloud Functions

Nếu bạn có chỉnh sửa trong thư mục `functions/`:

```bash
# Cài đặt dependencies cho functions
npm --prefix functions install

# Kiểm tra lint (ESLint)
npm --prefix functions run lint

# Đăng nhập và deploy (yêu cầu Firebase bật gói Blaze)
firebase login
firebase deploy --only functions
```

---

## 4. Kiểm Tra Trước Khi Gửi Pull Request

Trước khi commit và tạo Pull Request, vui lòng đảm bảo các lệnh sau không có lỗi:

```bash
# Kiểm tra phân tích tĩnh Flutter/Dart
flutter analyze

# Chạy toàn bộ unit & widget test
flutter test

# Nếu có sửa Cloud Functions
npm --prefix functions run lint
```

---

## 5. Quy Trình Đóng Góp

1. **Fork** repository này về tài khoản GitHub của bạn.
2. Tạo nhánh mới từ `main` với tên rõ ràng:
   - Tính năng mới: `feat/<ten-tinh-nang>`
   - Sửa lỗi: `fix/<ten-loi>`
   - Tài liệu: `docs/<noi-dung>`
3. Viết commit ngắn gọn, mô tả rõ thay đổi (khuyến nghị Conventional Commits, ví dụ: `fix: prevent duplicate favorite books`).
4. Cập nhật [CHANGELOG.md](./CHANGELOG.md) nếu thay đổi ảnh hưởng đến người dùng.
5. Tạo **Pull Request** vào nhánh `main` kèm mô tả ngắn về vấn đề, cách sửa và ảnh chụp màn hình (nếu có thay đổi UI).
