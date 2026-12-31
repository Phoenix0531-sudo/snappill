# SnapPill — PopClip & Smart AI Pill cho Windows & macOS

<p align="left">
  <a href="https://github.com/hoangquocviet-dev/snappill/actions/workflows/ci.yml"><img src="https://github.com/hoangquocviet-dev/snappill/actions/workflows/ci.yml/badge.svg" alt="CI Status" /></a>
  <a href="https://github.com/hoangquocviet-dev/snappill/releases"><img src="https://img.shields.io/github/v/release/hoangquocviet-dev/snappill?color=2563EB" alt="Latest Release" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-22C55E" alt="MIT License" /></a>
  <img src="https://img.shields.io/badge/platform-Windows%2010%2F11%20%7C%20macOS%2013%2B-18181B" alt="Platforms" />
</p>

> **Miễn phí 100% · Mã nguồn mở (MIT) · Không thu phí tháng · Không tracking**  
> Bôi đen văn bản ở bất kỳ ứng dụng nào trên **Windows 10/11** và **macOS 13+** (Chrome, Safari, Edge, VS Code, Word, PDF, Notes...) — thanh công cụ nổi kiểu PopClip bật lên ngay trên con trỏ mà **không làm mất vùng chọn**.

<p align="center">
  <img src="assets/snappill-preview.gif" alt="SnapPill Demo Preview" width="760" />
</p>

<p align="center">
  <a href="https://github.com/hoangquocviet-dev/snappill/releases"><strong>Tải bản Windows &amp; macOS (Releases)</strong></a> ·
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

### Bước 1: Tải về (Chạy ngay, không cần cài runtime)
Vào mục **[Releases](https://github.com/hoangquocviet-dev/snappill/releases)** trên GitHub và chọn đúng bản máy bạn:
- **Windows 10/11 (64-bit):** Tải 1 file duy nhất **`SnapPill.exe`** (hoặc `SnapPill-Windows-x64.zip`).
- **macOS 13+ (Apple Silicon M1/M2/M3/M4 & Intel):** Tải **`SnapPill-macOS.zip`**, giải nén và kéo `SnapPill.app` vào thư mục **Applications**.

### Bước 2: Mở & Setup trong 10 giây
- **Trên Windows:** Nhấp đúp mở `SnapPill.exe`. Lần đầu Windows SmartScreen hiện bảng cảnh báo xanh (do app mã nguồn mở cá nhân chưa mua chứng chỉ ký số) -> bấm **More info** -> **Run anyway**. Phím tắt bật/tắt nhanh: `Ctrl + Alt + P`.
- **Trên macOS:** Lần đầu mở `SnapPill.app`, nếu macOS chặn app chưa ký Apple Developer -> vào **System Settings -> Privacy & Security -> Open Anyway**. Sau đó bật quyền trong **Privacy & Security -> Accessibility -> SnapPill** để app đọc được đoạn chữ bạn bôi đen ở mọi ứng dụng.
- Mở **Cài đặt (Settings)** từ khay hệ thống / thanh Menu Bar để tùy chỉnh:
  - **Ngôn ngữ ứng dụng:** **Tiếng Việt** / **English** (đổi toàn bộ giao diện ngay lập tức) · **Giao diện:** **Dark** / **Light**
  - **Ngôn ngữ phiên dịch khi bôi đen:** Tự động (`Anh ↔ Việt`) hoặc chọn đích cố định (**Tiếng Việt, English, Nhật, Hàn, Trung, Pháp, Đức, Tây Ban Nha**)
  - *(Tùy chọn)* **AI (Ollama Local hoặc BYOK API Key):** Chọn nhà cung cấp (**Ollama**, **Google Gemini**, **OpenAI**, **DeepSeek**, **OpenRouter**), chọn model có sẵn ghi chú mức tốn token `(Tiết kiệm nhất · Vừa vừa · Mạnh nhất)`, dán API key (nếu dùng cloud) -> bấm **Kiểm tra AI** -> **Lưu cài đặt**. Các tính năng **Dịch nhanh, Copy sạch, Tính toán, Đổi tiền, Xem màu, Mở link, Mã QR** luôn miễn phí 100% không cần API key.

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

### Windows (C# WPF · .NET 10 SDK)
```powershell
# Chạy toàn bộ 29 unit tests (xUnit)
dotnet test SnapPill.sln -c Release

# Đóng gói 1 file SnapPill.exe duy nhất (chạy độc lập)
dotnet publish src/SnapPill/SnapPill.csproj `
  -c Release -r win-x64 --self-contained true `
  -p:PublishSingleFile=true `
  -p:IncludeNativeLibrariesForSelfExtract=true `
  -p:EnableCompressionInSingleFile=true `
  -o dist/win-x64
```

### macOS (Swift · AppKit · macOS 13+ Universal)
```bash
cd macos
swift test
./build_app.sh
# Thành phẩm: macos/dist/SnapPill.app & macos/dist/SnapPill-macOS.zip
```

---

## License & Bản quyền

- **Mã nguồn SnapPill:** Phát hành theo giấy phép **[MIT License](LICENSE)** — Copyright (c) 2026 Hoang Quoc Viet. Hoàn toàn miễn phí cho mục đích cá nhân và thương mại.
- **Thư viện bên thứ ba & miễn trừ nhãn hiệu:** Xem đầy đủ tại **[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)**. *(SnapPill là dự án mã nguồn mở độc lập viết sạch từ đầu, không liên kết hay sao chép mã nguồn từ PopClip hay SnipDo).*
