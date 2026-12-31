# SnapPill — PopClip & Smart AI Pill cho Windows 10/11

> **Miễn phí 100% · Mã nguồn mở (MIT) · Không thu phí tháng · Không tracking**  
> Bôi đen văn bản ở bất kỳ ứng dụng Windows nào (Chrome, Edge, VS Code, Word, PDF, Notepad) — thanh công cụ nổi kiểu PopClip bật lên ngay trên con trỏ mà **không làm mất vùng chọn**.

<p align="center">
  <img src="assets/snappill-preview.gif" alt="SnapPill Demo Preview" width="760" />
</p>

<p align="center">
  <a href="https://github.com/hoangquocviet-dev/snappill/releases"><strong>Tải SnapPill.exe (Windows 10/11 64-bit)</strong></a> ·
  <a href="https://github.com/hoangquocviet-dev/snappill/releases/download/v1.0.0/snappill-guide.mp4"><strong>Xem Video Hướng Dẫn Đầy Đủ (MP4 HD)</strong></a> ·
  <a href="#huong-dan-tai-setup-va-thuc-hien"><strong>Hướng dẫn 3 bước</strong></a>
</p>

---

## Video hướng dẫn (Tải + Setup + Thực hiện)

> Xem nhanh bản xem trước ở GIF phía trên, hoặc mở/tải trực tiếp video hướng dẫn HD 1280×720 đầy đủ 3 bước tại:  
> **[Xem / Tải `snappill-guide.mp4` (HD 720p, ~685 KB)](https://github.com/hoangquocviet-dev/snappill/releases/download/v1.0.0/snappill-guide.mp4)** *(Tải từ GitHub Releases -> Mở & Setup -> Thực hiện bôi đen thực tế).*

*(Khi tạo GitHub Release / chỉnh sửa README trực tiếp trên web GitHub, bạn cũng có thể kéo thả file `assets/snappill-guide.mp4` vào khung mô tả để GitHub tự tạo trình phát video inline có nút Play).*

---

## Ảnh chụp giao diện thực tế

| Thanh Pill nổi & Dịch nhanh miễn phí | Cửa sổ Cài đặt (Tiếng Việt / English · AI BYOK / Ollama) |
| :---: | :---: |
| ![SnapPill Demo](assets/screenshot-demo.png) | ![SnapPill Settings](assets/screenshot-settings.png) |

---

<a id="huong-dan-tai-setup-va-thuc-hien"></a>
## Hướng dẫn 3 bước: Tải -> Setup -> Thực hiện

### Bước 1: Tải về (1 file duy nhất, không cần cài đặt)
1. Vào mục **[Releases](https://github.com/hoangquocviet-dev/snappill/releases)** trên GitHub.
2. Tải file **`SnapPill.exe`** (hoặc gói nén `SnapPill-Windows-x64.zip`).
3. Không cần cài đặt, không cần cài thêm Python hay .NET Runtime.

### Bước 2: Mở & Setup trong 10 giây
1. Nhấp đúp mở **`SnapPill.exe`**.
   - *Lưu ý Windows SmartScreen:* Vì ứng dụng mã nguồn mở cá nhân chưa mua chứng chỉ ký số thương mại, lần đầu mở Windows có thể hiện bảng cảnh báo xanh -> bấm **More info (Thông tin thêm)** -> **Run anyway (Vẫn chạy)**.
2. Lần đầu chạy, SnapPill sẽ mở sẵn khung **Thử nhanh (Demo)** và thu gọn icon ở **khay hệ thống (System Tray)** góc dưới phải màn hình.
3. Nhấp chuột phải vào icon SnapPill dưới khay hệ thống -> chọn **Cài đặt...** để tùy chỉnh:
   - Ngôn ngữ giao diện: **Tiếng Việt** / **English**
   - Giao diện thanh Pill: **Dark** / **Light**
   - Bật **Tự khởi động cùng Windows** nếu muốn dùng hằng ngày
   - **Phím tắt bật/tắt nhanh mọi lúc:** `Ctrl + Alt + P`
4. *(Tùy chọn)* Cấu hình **AI (Ollama Local hoặc BYOK API Key)**:
   - Các nút **Dịch nhanh, Copy sạch, Tính toán, Đổi tiền, Xem màu, Mở link, Mã QR** hoạt động **100% miễn phí ngay lập tức không cần API key**.
   - Muốn dùng thêm **Tóm tắt / Sửa văn / Giải thích AI**, chọn **Ollama (Local - Free)** hoặc dán API Key cá nhân (**OpenAI, Google Gemini, DeepSeek, OpenRouter**), rồi bấm **Kiểm tra AI** -> **Lưu cài đặt**.

### Bước 3: Thực hiện (Bôi đen là dùng ngay!)
Mở bất kỳ trình duyệt, Word, PDF, VS Code hoặc chính cửa sổ **Thử nhanh** của SnapPill và dùng chuột **bôi đen**:

| Bạn bôi đen... | SnapPill làm ngay lập tức |
| :--- | :--- |
| Câu tiếng Anh / ngoại ngữ | Bấm **Dịch** -> hiện bản dịch tiếng Việt miễn phí + nút **Thay thế** dán đè |
| Biểu thức toán `(125,000 * 3) + 45,000` | Tự hiện chip xanh **`= 420,000`** ngay trên thanh Pill (bấm để copy) |
| Giá ngoại tệ `$29.99`, `249 USD`, `5000 JPY`, `500k` | Tự hiện chip quy đổi **`≈ ... ₫`** hoặc **`≈ $...`** |
| Mã màu `#6366F1` hoặc `rgb(99, 102, 241)` | Hiện chấm màu trực quan + bấm copy mã chuyển đổi |
| Đơn vị `10 inches`, `5 miles`, `150 lbs`, `72 °F` | Tự đổi ngay sang `cm`, `km`, `kg`, `°C` |
| Link website `https://...` | Hiện nút **Mở link** + **Mã QR** để quét nhanh bằng điện thoại |
| Đoạn văn / đoạn code dài | Bấm **Tóm tắt**, **Sửa văn** hoặc **Giải thích** (khi đã bật Ollama/BYOK) |

---

## Quyền riêng tư & An toàn

- **Không cướp focus cửa sổ** (`WS_EX_NOACTIVATE`), giữ nguyên vùng bôi đen để hỗ trợ nút **Thay thế (Replace)**.
- **Ưu tiên đọc qua Windows UI Automation**, chỉ fallback sang `Ctrl+C` khi ứng dụng không hỗ trợ và **tự khôi phục lại nội dung Clipboard cũ** của bạn.
- **Tự động im lặng** khi chạy game/ứng dụng toàn màn hình hoặc ứng dụng trong danh sách loại trừ (`KeePass`, `KeePassXC`, `1Password`, `Bitwarden`, `mstsc`, `Taskmgr`...).
- **Mã nguồn mở MIT 100%**, không telemetry, không gửi dữ liệu về server trung gian.

---

## Tự build & chạy Unit Tests từ mã nguồn

Yêu cầu: [.NET 10 SDK](https://dotnet.microsoft.com/download) trên Windows 10/11.

```powershell
# Chạy toàn bộ 24 unit tests (xUnit)
dotnet test SnapPill.sln -c Release

# Chạy trực tiếp cửa sổ thử nhanh
dotnet run --project src/SnapPill/SnapPill.csproj -- --demo

# Đóng gói 1 file SnapPill.exe duy nhất (chạy độc lập)
dotnet publish src/SnapPill/SnapPill.csproj `
  -c Release -r win-x64 --self-contained true `
  -p:PublishSingleFile=true `
  -p:IncludeNativeLibrariesForSelfExtract=true `
  -p:EnableCompressionInSingleFile=true `
  -o dist/win-x64
```

---

## License & Bản quyền

- **Mã nguồn SnapPill:** Phát hành theo giấy phép **[MIT License](LICENSE)** — Copyright (c) 2026 Hoang Quoc Viet. Hoàn toàn miễn phí cho mục đích cá nhân và thương mại.
- **Thư viện bên thứ ba & miễn trừ nhãn hiệu:** Xem đầy đủ tại **[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)**. *(SnapPill là dự án mã nguồn mở độc lập viết sạch từ đầu, không liên kết hay sao chép mã nguồn từ PopClip hay SnipDo).*
