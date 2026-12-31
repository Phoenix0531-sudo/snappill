using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using SnapPill.Core;
using SnapPill.Native;
using WpfColor = System.Windows.Media.Color;
using WpfColorConverter = System.Windows.Media.ColorConverter;

namespace SnapPill.UI;

public partial class ResultPopupWindow : Window
{
    private string _resultText = string.Empty;
    private IntPtr _sourceWindow = IntPtr.Zero;

    public event EventHandler? OpenSettingsRequested;

    public ResultPopupWindow()
    {
        InitializeComponent();
        SourceInitialized += (_, _) =>
        {
            var hwnd = new WindowInteropHelper(this).Handle;
            Win32Native.MakeNoActivateToolWindow(hwnd);
        };
    }

    public void ShowLoading(string title, string badge, double anchorLeft, double anchorTop, IntPtr sourceWindow, AppTheme theme)
    {
        _sourceWindow = sourceWindow;
        _resultText = string.Empty;
        ApplyTheme(theme);

        TitleText.Text = title;
        SetBadge(badge);
        TextScroll.Visibility = Visibility.Visible;
        QrContainer.Visibility = Visibility.Collapsed;
        ResultTextBox.Text = L.Loading;
        FooterPanel.Visibility = Visibility.Collapsed;

        PositionAndShow(anchorLeft, anchorTop);
    }

    public void ShowTextResult(string title, string badge, string text, bool canReplace, bool showSettingsButton, bool hideCopyButton = false)
    {
        _resultText = text;
        TitleText.Text = title;
        SetBadge(badge);

        TextScroll.Visibility = Visibility.Visible;
        QrContainer.Visibility = Visibility.Collapsed;
        ResultTextBox.Text = text;

        CopyBtn.Content = L.Copy;
        ReplaceBtn.Content = L.Replace;
        SettingsBtn.Content = L.Settings;

        CopyBtn.Visibility = (!hideCopyButton && !string.IsNullOrEmpty(text)) ? Visibility.Visible : Visibility.Collapsed;
        ReplaceBtn.Visibility = canReplace && !string.IsNullOrEmpty(text) ? Visibility.Visible : Visibility.Collapsed;
        SettingsBtn.Visibility = showSettingsButton ? Visibility.Visible : Visibility.Collapsed;
        FooterPanel.Visibility = Visibility.Visible;

        UpdateLayout();
        ClampToScreen();
    }

    public void ShowQrResult(string title, string caption, BitmapImage qrBitmap, double anchorLeft, double anchorTop, AppTheme theme)
    {
        _resultText = caption;
        _sourceWindow = IntPtr.Zero;
        ApplyTheme(theme);

        TitleText.Text = title;
        SetBadge("QR");
        TextScroll.Visibility = Visibility.Visible;
        ResultTextBox.Text = caption.Length > 140 ? caption[..140] + "..." : caption;
        QrImage.Source = qrBitmap;
        QrContainer.Visibility = Visibility.Visible;

        CopyBtn.Content = L.Copy;
        CopyBtn.Visibility = Visibility.Visible;
        ReplaceBtn.Visibility = Visibility.Collapsed;
        SettingsBtn.Visibility = Visibility.Collapsed;
        FooterPanel.Visibility = Visibility.Visible;

        PositionAndShow(anchorLeft, anchorTop);
    }

    public void HidePopup()
    {
        if (IsVisible) Hide();
    }

    private void SetBadge(string? badge)
    {
        if (string.IsNullOrWhiteSpace(badge))
        {
            BadgeBorder.Visibility = Visibility.Collapsed;
        }
        else
        {
            BadgeText.Text = badge;
            BadgeBorder.Visibility = Visibility.Visible;
        }
    }

    private void ApplyTheme(AppTheme theme)
    {
        if (theme == AppTheme.Dark)
        {
            CardBorder.Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#F518181B"));
            CardBorder.BorderBrush = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#38FFFFFF"));
            TitleText.Foreground = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#F4F4F5"));
            ResultTextBox.Foreground = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#E4E4E7"));
            ReplaceBtn.Foreground = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#E4E4E7"));
            ReplaceBtn.Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#24FFFFFF"));
        }
        else
        {
            CardBorder.Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#FAFFFFFF"));
            CardBorder.BorderBrush = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#26000000"));
            TitleText.Foreground = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#18181B"));
            ResultTextBox.Foreground = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#27272A"));
            ReplaceBtn.Foreground = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#18181B"));
            ReplaceBtn.Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#14000000"));
        }
    }

    private void PositionAndShow(double anchorLeft, double anchorTop)
    {
        Left = anchorLeft;
        Top = anchorTop;
        Show();
        UpdateLayout();
        ClampToScreen();
    }

    private void ClampToScreen()
    {
        var dpi = VisualTreeHelper.GetDpi(this);
        int px = (int)(Left * dpi.DpiScaleX);
        int py = (int)(Top * dpi.DpiScaleY);
        var screen = System.Windows.Forms.Screen.FromPoint(new System.Drawing.Point(px, py));
        double wLeft = screen.WorkingArea.Left / dpi.DpiScaleX;
        double wTop = screen.WorkingArea.Top / dpi.DpiScaleY;
        double wRight = screen.WorkingArea.Right / dpi.DpiScaleX;
        double wBottom = screen.WorkingArea.Bottom / dpi.DpiScaleY;

        Left = Math.Clamp(Left, wLeft + 6, Math.Max(wLeft + 6, wRight - ActualWidth - 6));
        Top = Math.Clamp(Top, wTop + 6, Math.Max(wTop + 6, wBottom - ActualHeight - 6));
    }

    private void CopyBtn_Click(object sender, RoutedEventArgs e)
    {
        if (!string.IsNullOrEmpty(_resultText))
        {
            ClipboardHelper.TrySetTextSafe(_resultText);
            CopyBtn.Content = L.Copied;
        }
    }

    private async void ReplaceBtn_Click(object sender, RoutedEventArgs e)
    {
        if (string.IsNullOrEmpty(_resultText)) return;
        string toPaste = _resultText;
        IntPtr target = _sourceWindow;
        Hide();
        await ClipboardHelper.ReplaceSelectionAsync(target, toPaste);
    }

    private void SettingsBtn_Click(object sender, RoutedEventArgs e)
    {
        Hide();
        OpenSettingsRequested?.Invoke(this, EventArgs.Empty);
    }

    private void CloseBtn_Click(object sender, RoutedEventArgs e)
    {
        Hide();
    }
}
