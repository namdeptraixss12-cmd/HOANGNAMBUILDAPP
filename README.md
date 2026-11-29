# Nam ios Studio (iOS 15.0 - 27.x)

Ứng dụng iOS đóng gói từ `index 2.html`, hỗ trợ đầy đủ chọn tệp bundle và xuất/lưu file đã chỉnh sửa trực tiếp qua ứng dụng **Tệp (Files)** trên iPhone/iPad.

## Cấu trúc thư mục chuẩn trên GitHub
- `project.yml`
- `.github/workflows/build-ipa.yml`
- `NamIOSStudio/NamIOSStudioApp.swift`
- `NamIOSStudio/ContentView.swift`
- `NamIOSStudio/Info.plist`
- `NamIOSStudio/index.html`

## Cách lấy file `.ipa`
1. Đẩy toàn bộ các file trên lên nhánh `main` của repository GitHub.
2. Mở tab **Actions** → chọn **Build iOS IPA**.
3. Đợi khoảng 2–3 phút hiện dấu tích xanh, kéo xuống mục **Artifacts** và tải **NamIOSStudio-IPA** (`NamIOSStudio-v2.6.ipa`).
