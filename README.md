# SnapPill — PopClip & Smart AI Selection Bar for Windows 10/11

> **Free, open-source (MIT), zero-subscription** floating action pill for Windows 10 & 11. Highlight any text anywhere — Chrome, Edge, VS Code, Word, PDF, Notepad — and a crisp PopClip-style toolbar pops up right above your cursor without stealing window focus.

*(Bản thay thế PopClip / SnipDo mã nguồn mở 100% miễn phí cho Windows 10/11 — không thu phí tháng, không tracking, không cần tài khoản.)*

---

## Tính năng nổi bật / Features

### Chạy ngay 100% miễn phí (Không cần API key / Zero Setup)
- **Smart Instant Chips** *(tự hiện ngay trên thanh Pill khi bôi đen)*:
  - **Tính nhẩm tức thì:** Bôi đen `(125,000 * 3) + 45,000` -> hiện ngay `= 420,000` (bấm để copy).
  - **Đổi tiền tệ tự động sang VND / USD:** Bôi đen `$29.99`, `249 USD`, `5000 JPY`, `500k` -> hiện ngay kết quả quy đổi.
  - **Xem trước mã màu:** Bôi đen `#6366F1` hoặc `rgb(99, 102, 241)` -> hiện chấm màu trực quan + bấm copy mã chuyển đổi.
  - **Đổi đơn vị nhanh:** `10 inches`, `5 miles`, `150 lbs`, `72 °F` -> tự đổi sang `cm`, `km`, `kg`, `°C`.
- **Dịch nhanh Anh ↔ Việt miễn phí:** Tự nhận diện tiếng Việt hay ngoại ngữ và dịch 1-click ngay trong thẻ nổi, có nút **Thay thế (Replace)** dán đè trực tiếp lên đoạn đang chọn.
- **Copy sạch (Plain Copy):** Xóa định dạng font/màu/khoảng trắng thừa khi copy.
- **Mở link & Tạo mã QR:** Tự nhận diện URL/domain để mở nhanh hoặc hiện mã QR quét bằng điện thoại.
- **Tìm nhanh Google:** 1 click tìm kiếm đoạn chữ đang chọn.

### Tùy chọn AI (Ollama Local hoặc BYOK API Key)
- **Tóm tắt (Summarize)** · **Sửa văn (Fix Grammar)** · **Giải thích văn bản / Code (Explain)**
- Hỗ trợ sẵn preset cho **Ollama (chạy offline 100% miễn phí)**, **OpenAI**, **Google Gemini**, **DeepSeek**, **OpenRouter**, và mọi endpoint tương thích OpenAI.
- Hỗ trợ nút **Thay thế (Replace)** dán đè kết quả AI vào thẳng ô nhập liệu bạn đang gõ.

### Nhẹ, sạch và tôn trọng quyền riêng tư
- **Không cướp focus cửa sổ** (`WS_EX_NOACTIVATE`): vùng chữ đang bôi đen không bị mất highlight.
- **Ưu tiên đọc qua Windows UI Automation**, chỉ fallback sang `Ctrl+C` khi cần và **tự khôi phục Clipboard cũ của bạn**.
- **Tự ẩn khi chạy game/app toàn màn hình** + danh sách ứng dụng loại trừ (`KeePass`, `1Password`, `Bitwarden`, v.v.).
- Phím tắt bật/tắt nhanh mọi lúc: **`Ctrl + Alt + P`**.

---

## Tải & Chạy nhanh / Download

1. Vào mục **[Releases](https://github.com/hoangquocviet-dev/snappill/releases)** và tải `SnapPill.exe` (hoặc `SnapPill-Windows-x64.zip`).
2. Chạy trực tiếp `SnapPill.exe` (không cần cài đặt, không cần cài thêm Python hay .NET Runtime).
3. *(Lưu ý Windows SmartScreen)*: Vì ứng dụng mã nguồn mở độc lập không mua chứng chỉ ký số thương mại, lần đầu mở Windows có thể hiện cảnh báo xanh — bấm **More info -> Run anyway**, hoặc tự build từ mã nguồn bên dưới.

---

## Tự build từ mã nguồn / Build from Source

Yêu cầu: [.NET 10 SDK](https://dotnet.microsoft.com/download) trên Windows 10/11.

```powershell
# Chạy unit tests
dotnet test SnapPill.sln -c Release

# Chạy trực tiếp chế độ demo
dotnet run --project src/SnapPill/SnapPill.csproj -- --demo

# Đóng gói 1 file SnapPill.exe duy nhất (self-contained, không cần cài .NET)
dotnet publish src/SnapPill/SnapPill.csproj `
  -c Release -r win-x64 --self-contained true `
  -p:PublishSingleFile=true `
  -p:IncludeNativeLibrariesForSelfExtract=true `
  -p:EnableCompressionInSingleFile=true `
  -o dist/win-x64
```

---

## License

[MIT License](LICENSE) — Hoàn toàn miễn phí cho mục đích cá nhân và thương mại.
