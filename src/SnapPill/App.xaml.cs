using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows;
using System.Windows.Interop;
using SnapPill.Core;
using SnapPill.Native;
using SnapPill.UI;
using Forms = System.Windows.Forms;

namespace SnapPill;

public partial class App : System.Windows.Application
{
    private const int HotkeyToggleId = 9001;
    private const uint VkP = 0x50;

    private Mutex? _singleInstanceMutex;
    private AppConfig _config = new();
    private SelectionDetector? _detector;
    private PillWindow? _pillWindow;
    private ResultPopupWindow? _resultWindow;
    private SettingsWindow? _settingsWindow;
    private DemoWindow? _demoWindow;
    private Forms.NotifyIcon? _trayIcon;
    private Forms.ToolStripMenuItem? _toggleMenuItem;
    private Forms.ToolStripMenuItem? _demoMenuItem;
    private Forms.ToolStripMenuItem? _settingsMenuItem;
    private Forms.ToolStripMenuItem? _exitMenuItem;
    private HwndSource? _hotkeyHwndSource;
    private IntPtr _lastSourceWindow = IntPtr.Zero;
    private CancellationTokenSource? _activeTaskCts;

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);

        _singleInstanceMutex = new Mutex(true, "Global\\SnapPill_SingleInstance_Mutex_v1", out bool createdNew);
        if (!createdNew)
        {
            Shutdown();
            return;
        }

        bool isFirstRun = !System.IO.File.Exists(ConfigManager.DefaultConfigPath);
        _config = ConfigManager.Load();
        L.Current = _config.Language;

        _pillWindow = new PillWindow();
        _pillWindow.CommandInvoked += OnPillCommandInvoked;

        _resultWindow = new ResultPopupWindow();
        _resultWindow.OpenSettingsRequested += (_, _) => ShowSettings();

        _detector = new SelectionDetector(() => _config, IsOverlayWindowHandle);
        _detector.SelectionCaptured += OnSelectionCaptured;
        _detector.DismissRequested += OnDismissRequested;
        _detector.Start();

        SetupTrayIcon();
        RegisterGlobalToggleHotkey();

        // Show friendly playground on first launch or if --demo flag passed
        if (isFirstRun || e.Args.Contains("--demo", StringComparer.OrdinalIgnoreCase))
        {
            ConfigManager.Save(_config);
            ShowDemoWindow();
        }
    }

    private bool IsOverlayWindowHandle(IntPtr hwnd)
    {
        if (hwnd == IntPtr.Zero) return false;
        IntPtr root = Win32Native.GetAncestor(hwnd, Win32Native.GA_ROOT);
        if (root == IntPtr.Zero) root = hwnd;
        try
        {
            if (_pillWindow != null)
            {
                var pillHwnd = new WindowInteropHelper(_pillWindow).Handle;
                if (pillHwnd != IntPtr.Zero && pillHwnd == root) return true;
            }
            if (_resultWindow != null)
            {
                var resHwnd = new WindowInteropHelper(_resultWindow).Handle;
                if (resHwnd != IntPtr.Zero && resHwnd == root) return true;
            }
        }
        catch { }
        return false;
    }

    private void OnSelectionCaptured(object? sender, SelectionCapturedEventArgs e)
    {
        Dispatcher.BeginInvoke(() =>
        {
            if (!_config.Enabled) return;
            _lastSourceWindow = e.SourceWindow;
            var analysis = SmartTextAnalyzer.Analyze(e.SelectedText);
            _resultWindow?.HidePopup();
            _pillWindow?.ShowForSelection(analysis, e.ScreenX, e.ScreenY, _config.Theme);
        });
    }

    private void OnDismissRequested(object? sender, EventArgs e)
    {
        Dispatcher.BeginInvoke(() =>
        {
            _pillWindow?.HidePill();
            _resultWindow?.HidePopup();
        });
    }

    private async void OnPillCommandInvoked(object? sender, PillCommandEventArgs e)
    {
        double anchorLeft = _pillWindow?.Left ?? 200;
        double anchorTop = (_pillWindow?.Top ?? 200) + (_pillWindow?.ActualHeight ?? 48) - 10;
        _pillWindow?.HidePill();

        var analysis = e.Analysis;

        switch (e.Kind)
        {
            case PillCommandKind.CopyChip:
                if (analysis.InstantChip != null)
                    ClipboardHelper.TrySetTextSafe(analysis.InstantChip.CopyValue);
                return;

            case PillCommandKind.CopyClean:
                ClipboardHelper.TrySetTextSafe(analysis.CleanText);
                return;

            case PillCommandKind.OpenUrl:
                if (!string.IsNullOrEmpty(analysis.NormalizedUrl))
                {
                    OpenExternalUrl(analysis.NormalizedUrl);
                }
                return;

            case PillCommandKind.SearchWeb:
                OpenExternalUrl("https://www.google.com/search?q=" + Uri.EscapeDataString(analysis.CleanText));
                return;

            case PillCommandKind.QrCode:
                try
                {
                    string qrText = analysis.NormalizedUrl ?? analysis.CleanText;
                    if (qrText.Length > 1000) qrText = qrText[..1000];
                    var bmp = QrCodeHelper.GenerateQrBitmap(qrText);
                    _resultWindow?.ShowQrResult(L.QrCode, qrText, bmp, anchorLeft, anchorTop, _config.Theme);
                }
                catch { }
                return;

            case PillCommandKind.TranslateFree:
                await RunAsyncResult(L.Translate, "FREE", anchorLeft, anchorTop, canReplace: true, async ct =>
                {
                    var (translated, dir) = await FreeTranslator.TranslateAutoAsync(
                        analysis.CleanText,
                        analysis.IsVietnamese,
                        _config.TargetTranslateLanguage,
                        ct);
                    return (translated, dir, false);
                });
                return;

            case PillCommandKind.AiSummarize:
                await RunAiAction(L.AiSummarize, AiActionType.Summarize, analysis, anchorLeft, anchorTop, canReplace: false);
                return;

            case PillCommandKind.AiFixGrammar:
                await RunAiAction(L.AiFixGrammar, AiActionType.FixGrammar, analysis, anchorLeft, anchorTop, canReplace: true);
                return;

            case PillCommandKind.AiExplain:
                await RunAiAction(L.AiExplain, AiActionType.Explain, analysis, anchorLeft, anchorTop, canReplace: false);
                return;

            case PillCommandKind.OpenSettings:
                ShowSettings();
                return;
        }
    }

    private async Task RunAiAction(string title, AiActionType action, SmartAnalysisResult analysis, double left, double top, bool canReplace)
    {
        if (!_config.HasConfiguredAi)
        {
            _resultWindow?.ShowLoading(L.AiNotConfiguredTitle, "BYOK", left, top, _lastSourceWindow, _config.Theme);
            _resultWindow?.ShowTextResult(L.AiNotConfiguredTitle, "BYOK / Ollama", L.AiNotConfiguredHint, canReplace: false, showSettingsButton: true);
            return;
        }

        string badge = _config.AiProvider == AiProviderKind.Ollama ? "Ollama" : _config.AiModel;
        await RunAsyncResult(title, badge, left, top, canReplace, async ct =>
        {
            string res = await AiClient.RunActionAsync(_config, action, analysis.CleanText, analysis.IsVietnamese, ct);
            return (res, badge, false);
        });
    }

    private async Task RunAsyncResult(
        string title,
        string initialBadge,
        double left,
        double top,
        bool canReplace,
        Func<CancellationToken, Task<(string Text, string Badge, bool ShowSettings)>> work)
    {
        _activeTaskCts?.Cancel();
        _activeTaskCts = new CancellationTokenSource();
        var ct = _activeTaskCts.Token;

        _resultWindow?.ShowLoading(title, initialBadge, left, top, _lastSourceWindow, _config.Theme);

        try
        {
            var (text, badge, showSettings) = await work(ct);
            if (!ct.IsCancellationRequested)
            {
                _resultWindow?.ShowTextResult(title, badge, text, canReplace, showSettings);
            }
        }
        catch (OperationCanceledException)
        {
        }
        catch (Exception ex)
        {
            if (!ct.IsCancellationRequested)
            {
                _resultWindow?.ShowTextResult(title, L.T("Chưa kết nối AI", "AI Notice"), ex.Message, canReplace: false, showSettingsButton: true, hideCopyButton: true);
            }
        }
    }

    private void SetupTrayIcon()
    {
        _trayIcon = new Forms.NotifyIcon
        {
            Icon = CreateProgrammaticTrayIcon(_config.Enabled),
            Text = "SnapPill — Floating Selection Toolbar",
            Visible = true
        };

        var menu = new Forms.ContextMenuStrip();
        _toggleMenuItem = new Forms.ToolStripMenuItem(_config.Enabled ? L.TrayEnable : L.TrayDisabled);
        _toggleMenuItem.Click += (_, _) => ToggleEnabled();

        _demoMenuItem = new Forms.ToolStripMenuItem(L.TrayDemo);
        _demoMenuItem.Click += (_, _) => ShowDemoWindow();

        _settingsMenuItem = new Forms.ToolStripMenuItem(L.TraySettings);
        _settingsMenuItem.Click += (_, _) => ShowSettings();

        _exitMenuItem = new Forms.ToolStripMenuItem(L.TrayExit);
        _exitMenuItem.Click += (_, _) => ExitApp();

        menu.Items.Add(_toggleMenuItem);
        menu.Items.Add(_demoMenuItem);
        menu.Items.Add(_settingsMenuItem);
        menu.Items.Add(new Forms.ToolStripSeparator());
        menu.Items.Add(_exitMenuItem);

        _trayIcon.ContextMenuStrip = menu;
        _trayIcon.DoubleClick += (_, _) => ShowSettings();
    }

    private void ToggleEnabled()
    {
        _config.Enabled = !_config.Enabled;
        ConfigManager.Save(_config);
        UpdateTrayVisuals();
        if (!_config.Enabled)
        {
            _pillWindow?.HidePill();
            _resultWindow?.HidePopup();
        }
        _trayIcon?.ShowBalloonTip(1400, "SnapPill", _config.Enabled ? L.TrayEnable : L.TrayDisabled, Forms.ToolTipIcon.None);
    }

    private void UpdateTrayVisuals()
    {
        if (_trayIcon != null)
        {
            _trayIcon.Icon?.Dispose();
            _trayIcon.Icon = CreateProgrammaticTrayIcon(_config.Enabled);
        }
        if (_toggleMenuItem != null)
            _toggleMenuItem.Text = _config.Enabled ? L.TrayEnable : L.TrayDisabled;
        if (_demoMenuItem != null)
            _demoMenuItem.Text = L.TrayDemo;
        if (_settingsMenuItem != null)
            _settingsMenuItem.Text = L.TraySettings;
        if (_exitMenuItem != null)
            _exitMenuItem.Text = L.TrayExit;
        if (_demoWindow is { IsVisible: true })
            _demoWindow.ApplyLocalization();
    }

    private void ShowSettings()
    {
        if (_settingsWindow is { IsVisible: true })
        {
            _settingsWindow.Activate();
            return;
        }

        _settingsWindow = new SettingsWindow(_config);
        _settingsWindow.ConfigSaved += (_, updated) =>
        {
            _config = updated;
            L.Current = updated.Language;
            UpdateTrayVisuals();
        };
        _settingsWindow.Show();
    }

    private void ShowDemoWindow()
    {
        if (_demoWindow is { IsVisible: true })
        {
            _demoWindow.Activate();
            return;
        }

        _demoWindow = new DemoWindow();
        _demoWindow.OpenSettingsRequested += (_, _) => ShowSettings();
        _demoWindow.Show();
    }

    private void RegisterGlobalToggleHotkey()
    {
        var p = new HwndSourceParameters("SnapPillHotkeyHost")
        {
            Width = 0,
            Height = 0,
            WindowStyle = 0
        };
        _hotkeyHwndSource = new HwndSource(p);
        _hotkeyHwndSource.AddHook(HotkeyWndProc);
        Win32Native.RegisterHotKey(
            _hotkeyHwndSource.Handle,
            HotkeyToggleId,
            Win32Native.MOD_CONTROL | Win32Native.MOD_ALT | Win32Native.MOD_NOREPEAT,
            VkP);
    }

    private IntPtr HotkeyWndProc(IntPtr hwnd, int msg, IntPtr wParam, IntPtr lParam, ref bool handled)
    {
        if (msg == Win32Native.WM_HOTKEY && wParam.ToInt32() == HotkeyToggleId)
        {
            ToggleEnabled();
            handled = true;
        }
        return IntPtr.Zero;
    }

    private static void OpenExternalUrl(string url)
    {
        try
        {
            Process.Start(new ProcessStartInfo(url) { UseShellExecute = true });
        }
        catch { }
    }

    private static Icon CreateProgrammaticTrayIcon(bool enabled)
    {
        using var bmp = new Bitmap(32, 32);
        using var g = Graphics.FromImage(bmp);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Color.Transparent);

        using var bgBrush = new SolidBrush(enabled ? Color.FromArgb(37, 99, 235) : Color.FromArgb(113, 113, 122));
        using var path = new GraphicsPath();
        path.AddArc(2, 7, 18, 18, 90, 180);
        path.AddArc(12, 7, 18, 18, 270, 180);
        path.CloseFigure();
        g.FillPath(bgBrush, path);

        using var dotBrush = new SolidBrush(Color.White);
        g.FillEllipse(dotBrush, 8, 13, 6, 6);
        g.FillEllipse(dotBrush, 18, 13, 6, 6);

        IntPtr hIcon = bmp.GetHicon();
        try
        {
            using var temp = Icon.FromHandle(hIcon);
            return (Icon)temp.Clone();
        }
        finally
        {
            Win32Native.DestroyIcon(hIcon);
        }
    }

    private void ExitApp()
    {
        _activeTaskCts?.Cancel();
        if (_hotkeyHwndSource != null)
        {
            Win32Native.UnregisterHotKey(_hotkeyHwndSource.Handle, HotkeyToggleId);
            _hotkeyHwndSource.Dispose();
        }
        _detector?.Dispose();
        if (_trayIcon != null)
        {
            _trayIcon.Visible = false;
            _trayIcon.Dispose();
        }
        _singleInstanceMutex?.ReleaseMutex();
        _singleInstanceMutex?.Dispose();
        Shutdown();
    }
}
