using System.Windows;
using SnapPill.Core;

namespace SnapPill.UI;

public partial class DemoWindow : Window
{
    public event EventHandler? OpenSettingsRequested;

    public DemoWindow()
    {
        InitializeComponent();
        ApplyLocalization();
    }

    public void ApplyLocalization()
    {
        Title = L.T(
            "SnapPill — Thử nhanh (Highlight bất kỳ dòng nào bên dưới)",
            "SnapPill — Quick Playground (Highlight any line below)");
        DemoHeaderText.Text = L.T(
            "SnapPill đang chạy ngầm ở khay hệ thống",
            "SnapPill is running quietly in your System Tray");
        DemoSubtitleText.Text = L.T(
            "Hãy dùng chuột BÔI ĐEN thử bất kỳ dòng nào bên dưới để thấy thanh Pill bật lên ngay lập tức:",
            "Drag your mouse to HIGHLIGHT any line below to see the floating Pill pop up instantly:");
        DemoSettingsBtn.Content = L.T("Mở Cài đặt Ngôn ngữ / AI", "Open Language & AI Settings");
        DemoCloseBtn.Content = L.T("Thu nhỏ xuống khay hệ thống", "Minimize to System Tray");

        SandboxTextBox.Text = L.Current == AppLanguage.Vietnamese
            ? "1. Dịch miễn phí (bôi đen câu này):\n" +
              "   SnapPill brings a clean, lightweight PopClip experience to Windows & macOS with zero subscriptions.\n\n" +
              "2. Tính nhanh ngay trên thanh Pill (bôi đen biểu thức):\n" +
              "   (125,000 * 3) + 45,000\n\n" +
              "3. Đổi tiền tự động sang VND (bôi đen giá tiền):\n" +
              "   $29.99    hoặc    2347$    hoặc    5000 JPY\n\n" +
              "4. Xem trước mã màu HEX & copy RGB:\n" +
              "   #6366F1\n\n" +
              "5. Mở link nhanh hoặc tạo mã QR:\n" +
              "   https://github.com/hoangquocviet-dev/snappill\n\n" +
              "6. Thử sửa văn / thay thế trực tiếp (ô này chỉnh sửa được):\n" +
              "   toi dang thu tinh nang sua van ban va thay the truc tiep tren windows."
            : "1. Instant Free Translation (highlight this line):\n" +
              "   Xin chào mọi người, SnapPill là công cụ mã nguồn mở miễn phí cho Windows và macOS.\n\n" +
              "2. Instant Math right on the Pill (highlight expression):\n" +
              "   (125,000 * 3) + 45,000\n\n" +
              "3. Automatic Currency Conversion (highlight price):\n" +
              "   $29.99    or    2347$    or    5000 JPY\n\n" +
              "4. Color Swatch Preview & RGB Copy:\n" +
              "   #6366F1\n\n" +
              "5. Quick Open Link or Generate QR Code:\n" +
              "   https://github.com/hoangquocviet-dev/snappill\n\n" +
              "6. Try AI Grammar Fix & Direct Replace (editable box):\n" +
              "   this sentence has few grammer mistake that ai can fixed cleanly.";
    }

    private void OpenSettings_Click(object sender, RoutedEventArgs e) =>
        OpenSettingsRequested?.Invoke(this, EventArgs.Empty);

    private void Close_Click(object sender, RoutedEventArgs e) => Close();
}
