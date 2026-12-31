using System.Windows;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Shapes;
using SnapPill.Core;
using SnapPill.Native;
using WpfBrush = System.Windows.Media.Brush;
using WpfButton = System.Windows.Controls.Button;
using WpfColor = System.Windows.Media.Color;
using WpfColorConverter = System.Windows.Media.ColorConverter;
using WpfCursors = System.Windows.Input.Cursors;

namespace SnapPill.UI;

public enum PillCommandKind
{
    CopyChip,
    CopyClean,
    OpenUrl,
    TranslateFree,
    SearchWeb,
    QrCode,
    AiSummarize,
    AiFixGrammar,
    AiExplain,
    OpenSettings
}

public sealed record PillCommandEventArgs(PillCommandKind Kind, SmartAnalysisResult Analysis);

public partial class PillWindow : Window
{
    private SmartAnalysisResult? _currentAnalysis;
    private AppTheme _theme = AppTheme.Dark;

    public event EventHandler<PillCommandEventArgs>? CommandInvoked;

    public PillWindow()
    {
        InitializeComponent();
        SourceInitialized += (_, _) =>
        {
            var hwnd = new WindowInteropHelper(this).Handle;
            Win32Native.MakeNoActivateToolWindow(hwnd);
        };
    }

    public void ShowForSelection(SmartAnalysisResult analysis, int screenX, int screenY, AppTheme theme)
    {
        _currentAnalysis = analysis;
        _theme = theme;

        ApplyTheme(theme);
        BuildButtons(analysis);

        // Measure to position cleanly above the selected text
        Opacity = 0;
        Show();
        UpdateLayout();

        var dpi = VisualTreeHelper.GetDpi(this);
        double dipX = screenX / dpi.DpiScaleX;
        double dipY = screenY / dpi.DpiScaleY;

        var screen = System.Windows.Forms.Screen.FromPoint(new System.Drawing.Point(screenX, screenY));
        double workLeft = screen.WorkingArea.Left / dpi.DpiScaleX;
        double workTop = screen.WorkingArea.Top / dpi.DpiScaleY;
        double workRight = screen.WorkingArea.Right / dpi.DpiScaleX;
        double workBottom = screen.WorkingArea.Bottom / dpi.DpiScaleY;

        double targetLeft = dipX - ActualWidth / 2.0;
        double targetTop = dipY - ActualHeight - 6;

        // Flip below cursor if too close to top edge
        if (targetTop < workTop + 4)
        {
            targetTop = dipY + 18;
        }

        targetLeft = Math.Clamp(targetLeft, workLeft + 4, Math.Max(workLeft + 4, workRight - ActualWidth - 4));
        targetTop = Math.Clamp(targetTop, workTop + 4, Math.Max(workTop + 4, workBottom - ActualHeight - 4));

        Left = targetLeft;
        Top = targetTop;

        var fadeIn = new DoubleAnimation(0, 1, TimeSpan.FromMilliseconds(120))
        {
            EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut }
        };
        BeginAnimation(OpacityProperty, fadeIn);
    }

    public void HidePill()
    {
        if (IsVisible)
        {
            Hide();
        }
    }

    private void ApplyTheme(AppTheme theme)
    {
        if (theme == AppTheme.Dark)
        {
            PillBorder.Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#F218181B"));
            PillBorder.BorderBrush = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#38FFFFFF"));
        }
        else
        {
            PillBorder.Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#F7FFFFFF"));
            PillBorder.BorderBrush = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString("#26000000"));
        }
    }

    private void BuildButtons(SmartAnalysisResult analysis)
    {
        ButtonsPanel.Children.Clear();

        // 1. Instant Smart Chip (Math / Currency / Unit / Color)
        if (analysis.InstantChip is { } chip)
        {
            ButtonsPanel.Children.Add(CreateChipButton(chip));
            ButtonsPanel.Children.Add(CreateSeparator());
        }

        // 2. Context-aware URL Open button
        if (analysis.IsUrl)
        {
            ButtonsPanel.Children.Add(CreateActionButton("\uE8A7", L.OpenUrl, PillCommandKind.OpenUrl, accent: true));
        }

        // 3. Core Zero-Setup Actions
        ButtonsPanel.Children.Add(CreateActionButton("\uE8C8", L.CopyClean, PillCommandKind.CopyClean));
        ButtonsPanel.Children.Add(CreateActionButton("\uE8C1", L.Translate, PillCommandKind.TranslateFree, accent: !analysis.IsUrl));

        if (!analysis.IsUrl)
        {
            ButtonsPanel.Children.Add(CreateActionButton("\uE721", L.Search, PillCommandKind.SearchWeb));
        }

        ButtonsPanel.Children.Add(CreateActionButton("\uED14", L.QrCode, PillCommandKind.QrCode));

        // 4. AI Actions divider + buttons
        ButtonsPanel.Children.Add(CreateSeparator());

        if (analysis.LooksLikeCode)
        {
            ButtonsPanel.Children.Add(CreateActionButton("\uE943", L.AiExplain, PillCommandKind.AiExplain));
            ButtonsPanel.Children.Add(CreateActionButton("\uE8F1", L.AiSummarize, PillCommandKind.AiSummarize));
        }
        else
        {
            ButtonsPanel.Children.Add(CreateActionButton("\uE8F1", L.AiSummarize, PillCommandKind.AiSummarize));
            ButtonsPanel.Children.Add(CreateActionButton("\uE70F", L.AiFixGrammar, PillCommandKind.AiFixGrammar));
            ButtonsPanel.Children.Add(CreateActionButton("\uE946", L.AiExplain, PillCommandKind.AiExplain));
        }
    }

    private UIElement CreateChipButton(SmartChipInfo chip)
    {
        bool dark = _theme == AppTheme.Dark;
        WpfBrush bg = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(dark ? "#2B22C55E" : "#1F16A34A"));
        WpfBrush fg = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(dark ? "#86EFAC" : "#15803D"));

        var sp = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
        if (!string.IsNullOrEmpty(chip.HexColorPreview))
        {
            try
            {
                var dot = new Ellipse
                {
                    Width = 11,
                    Height = 11,
                    Margin = new Thickness(0, 0, 6, 0),
                    Fill = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(chip.HexColorPreview)),
                    Stroke = new SolidColorBrush(Colors.White),
                    StrokeThickness = 1
                };
                sp.Children.Add(dot);
            }
            catch { }
        }

        sp.Children.Add(new TextBlock
        {
            Text = chip.Label,
            FontFamily = new System.Windows.Media.FontFamily("Segoe UI Semibold"),
            FontSize = 12,
            Foreground = fg,
            VerticalAlignment = VerticalAlignment.Center
        });

        var btn = new WpfButton
        {
            Content = sp,
            ToolTip = chip.Tooltip ?? L.Copy,
            Cursor = WpfCursors.Hand,
            Focusable = false,
            Padding = new Thickness(9, 5, 9, 5),
            Margin = new Thickness(1, 0, 1, 0),
            Background = bg,
            BorderThickness = new Thickness(0),
            Template = BuildRoundedButtonTemplate(10, dark ? "#4522C55E" : "#3516A34A")
        };

        btn.Click += (_, _) =>
        {
            if (_currentAnalysis != null)
                CommandInvoked?.Invoke(this, new PillCommandEventArgs(PillCommandKind.CopyChip, _currentAnalysis));
        };
        return btn;
    }

    private WpfButton CreateActionButton(string glyph, string label, PillCommandKind kind, bool accent = false)
    {
        bool dark = _theme == AppTheme.Dark;
        WpfBrush fg = accent
            ? new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(dark ? "#93C5FD" : "#2563EB"))
            : new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(dark ? "#F4F4F5" : "#18181B"));
        string hoverHex = dark ? "#24FFFFFF" : "#14000000";

        var sp = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
        sp.Children.Add(new TextBlock
        {
            Text = glyph,
            FontFamily = new System.Windows.Media.FontFamily("Segoe MDL2 Assets"),
            FontSize = 12.5,
            Foreground = fg,
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(0, 0, 5, 0)
        });
        sp.Children.Add(new TextBlock
        {
            Text = label,
            FontFamily = new System.Windows.Media.FontFamily("Segoe UI"),
            FontSize = 12,
            FontWeight = accent ? FontWeights.SemiBold : FontWeights.Normal,
            Foreground = fg,
            VerticalAlignment = VerticalAlignment.Center
        });

        var btn = new WpfButton
        {
            Content = sp,
            Cursor = WpfCursors.Hand,
            Focusable = false,
            Padding = new Thickness(8, 5, 8, 5),
            Margin = new Thickness(1, 0, 1, 0),
            Background = System.Windows.Media.Brushes.Transparent,
            BorderThickness = new Thickness(0),
            Template = BuildRoundedButtonTemplate(10, hoverHex)
        };

        btn.Click += (_, _) =>
        {
            if (_currentAnalysis != null)
                CommandInvoked?.Invoke(this, new PillCommandEventArgs(kind, _currentAnalysis));
        };
        return btn;
    }

    private Border CreateSeparator()
    {
        bool dark = _theme == AppTheme.Dark;
        return new Border
        {
            Width = 1,
            Height = 16,
            Margin = new Thickness(4, 0, 4, 0),
            Background = new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(dark ? "#28FFFFFF" : "#22000000"))
        };
    }

    private static ControlTemplate BuildRoundedButtonTemplate(double radius, string hoverBgHex)
    {
        var template = new ControlTemplate(typeof(WpfButton));
        var borderFactory = new FrameworkElementFactory(typeof(Border), "bd");
        borderFactory.SetValue(Border.CornerRadiusProperty, new CornerRadius(radius));
        borderFactory.SetValue(Border.BackgroundProperty, new TemplateBindingExtension(BackgroundProperty));
        borderFactory.SetValue(Border.PaddingProperty, new TemplateBindingExtension(PaddingProperty));

        var contentFactory = new FrameworkElementFactory(typeof(ContentPresenter));
        contentFactory.SetValue(HorizontalAlignmentProperty, System.Windows.HorizontalAlignment.Center);
        contentFactory.SetValue(VerticalAlignmentProperty, VerticalAlignment.Center);
        borderFactory.AppendChild(contentFactory);

        template.VisualTree = borderFactory;

        var hoverTrigger = new Trigger { Property = IsMouseOverProperty, Value = true };
        hoverTrigger.Setters.Add(new Setter(
            Border.BackgroundProperty,
            new SolidColorBrush((WpfColor)WpfColorConverter.ConvertFromString(hoverBgHex)),
            "bd"));
        template.Triggers.Add(hoverTrigger);

        return template;
    }
}
