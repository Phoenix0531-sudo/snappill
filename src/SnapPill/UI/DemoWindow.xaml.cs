using System.Windows;

namespace SnapPill.UI;

public partial class DemoWindow : Window
{
    public event EventHandler? OpenSettingsRequested;

    public DemoWindow()
    {
        InitializeComponent();
        SandboxTextBox.Text =
            "1. Dịch Anh → Việt miễn phí (bôi đen câu này):\n" +
            "   SnapPill brings a clean, lightweight PopClip experience to Windows with zero subscriptions.\n\n" +
            "2. Tính nhanh ngay trên thanh Pill (bôi đen biểu thức):\n" +
            "   (125,000 * 3) + 45,000\n\n" +
            "3. Đổi tiền tự động sang VND (bôi đen giá tiền):\n" +
            "   $29.99    hoặc    249 USD    hoặc    5000 JPY\n\n" +
            "4. Xem trước mã màu HEX & copy RGB:\n" +
            "   #6366F1\n\n" +
            "5. Mở link nhanh hoặc tạo mã QR:\n" +
            "   https://github.com/hoangquocviet-dev/snappill\n\n" +
            "6. Thử sửa văn / thay thế trực tiếp (ô này chỉnh sửa được):\n" +
            "   toi dang thu tinh nang sua van ban va thay the truc tiep tren windows.";
    }

    private void OpenSettings_Click(object sender, RoutedEventArgs e) =>
        OpenSettingsRequested?.Invoke(this, EventArgs.Empty);

    private void Close_Click(object sender, RoutedEventArgs e) => Close();
}
