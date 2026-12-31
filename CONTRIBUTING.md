# Contributing to SnapPill

Cảm ơn bạn đã quan tâm đóng góp cho **SnapPill**! Mọi Pull Request (sửa lỗi, thêm tính năng mới, cải thiện UI/UX hoặc dịch thuật) đều được hoan nghênh.

## 1. Chọn Issue để bắt đầu
- Xem danh sách [Issues](https://github.com/hoangquocviet-dev/snappill/issues) — các bài gắn nhãn **`good first issue`** rất phù hợp cho người mới.
- Hãy bình luận ngắn vào issue bạn muốn nhận để tránh trùng công việc.

## 2. Chạy build & test cục bộ

### Windows (.NET 10 SDK)
```powershell
dotnet test SnapPill.sln -c Release
dotnet run --project src/SnapPill/SnapPill.csproj -- --demo
```

### macOS (macOS 13+ / Swift 5.9+)
```bash
cd macos
swift test
swift run SnapPillMac --demo
```

## 3. Quy tắc Pull Request
- Fork repo và tạo nhánh mới từ `main` (ví dụ: `feat/esc-dismiss` hoặc `fix/currency-rate`).
- Đảm bảo **CI (`windows-ci` & `macos-ci`) xanh 100%** không có lỗi hay cảnh báo build.
- Không commit API key cá nhân hoặc file build tạm (`bin/`, `obj/`, `dist/`, `.build/`).
- Bổ sung unit test cho các thay đổi ở tầng logic (`Core`).
