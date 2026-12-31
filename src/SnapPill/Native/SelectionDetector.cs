using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Windows.Automation;
using SnapPill.Core;

namespace SnapPill.Native;

public sealed record SelectionCapturedEventArgs(
    string SelectedText,
    int ScreenX,
    int ScreenY,
    IntPtr SourceWindow);

public sealed class SelectionDetector : IDisposable
{
    private readonly Func<AppConfig> _configProvider;
    private readonly Func<IntPtr, bool> _isOverlayWindow;
    private readonly Win32Native.LowLevelMouseProc _hookProc;

    private IntPtr _hookId = IntPtr.Zero;
    private bool _isMouseDown;
    private Win32Native.POINT _mouseDownPoint;
    private long _mouseDownTick;

    private long _lastClickUpTick;
    private Win32Native.POINT _lastClickUpPoint;
    private int _clickStreak;

    private CancellationTokenSource? _pendingCaptureCts;
    private bool _disposed;

    public event EventHandler<SelectionCapturedEventArgs>? SelectionCaptured;
    public event EventHandler? DismissRequested;

    public SelectionDetector(Func<AppConfig> configProvider, Func<IntPtr, bool> isOverlayWindow)
    {
        _configProvider = configProvider;
        _isOverlayWindow = isOverlayWindow;
        _hookProc = HookCallback;
    }

    public void Start()
    {
        if (_hookId != IntPtr.Zero) return;
        using var curProcess = Process.GetCurrentProcess();
        using var curModule = curProcess.MainModule;
        IntPtr hMod = Win32Native.GetModuleHandle(curModule?.ModuleName);
        _hookId = Win32Native.SetWindowsHookEx(Win32Native.WH_MOUSE_LL, _hookProc, hMod, 0);
    }

    public void Stop()
    {
        _pendingCaptureCts?.Cancel();
        if (_hookId != IntPtr.Zero)
        {
            Win32Native.UnhookWindowsHookEx(_hookId);
            _hookId = IntPtr.Zero;
        }
    }

    private IntPtr HookCallback(int nCode, IntPtr wParam, IntPtr lParam)
    {
        if (nCode >= 0)
        {
            int msg = wParam.ToInt32();
            var hookStruct = Marshal.PtrToStructure<Win32Native.MSLLHOOKSTRUCT>(lParam);

            if (msg == Win32Native.WM_LBUTTONDOWN)
            {
                OnLeftButtonDown(hookStruct.pt);
            }
            else if (msg == Win32Native.WM_LBUTTONUP)
            {
                OnLeftButtonUp(hookStruct.pt);
            }
            else if (msg is Win32Native.WM_RBUTTONDOWN or Win32Native.WM_MOUSEWHEEL)
            {
                if (!IsPointInOwnProcess(hookStruct.pt))
                {
                    _pendingCaptureCts?.Cancel();
                    DismissRequested?.Invoke(this, EventArgs.Empty);
                }
            }
        }

        return Win32Native.CallNextHookEx(_hookId, nCode, wParam, lParam);
    }

    private void OnLeftButtonDown(Win32Native.POINT pt)
    {
        if (IsPointInOwnProcess(pt))
        {
            _isMouseDown = false;
            return;
        }

        _pendingCaptureCts?.Cancel();
        DismissRequested?.Invoke(this, EventArgs.Empty);

        _isMouseDown = true;
        _mouseDownPoint = pt;
        _mouseDownTick = Environment.TickCount64;
    }

    private void OnLeftButtonUp(Win32Native.POINT pt)
    {
        if (!_isMouseDown) return;
        _isMouseDown = false;

        var cfg = _configProvider();
        if (!cfg.Enabled) return;

        if (IsPointInOwnProcess(pt)) return;

        long now = Environment.TickCount64;
        long dragDuration = now - _mouseDownTick;
        int dx = pt.X - _mouseDownPoint.X;
        int dy = pt.Y - _mouseDownPoint.Y;
        double dist = Math.Sqrt(dx * dx + dy * dy);

        uint dblClickMs = Math.Max(Win32Native.GetDoubleClickTime(), 350u);
        int clickDist = Math.Abs(pt.X - _lastClickUpPoint.X) + Math.Abs(pt.Y - _lastClickUpPoint.Y);
        if (now - _lastClickUpTick <= dblClickMs && clickDist <= 10)
        {
            _clickStreak++;
        }
        else
        {
            _clickStreak = 1;
        }
        _lastClickUpTick = now;
        _lastClickUpPoint = pt;

        bool isDragSelection = dist >= 12 && dragDuration is >= 40 and <= 12000;
        bool isMultiClickSelection = _clickStreak is 2 or 3 && dist < 12;

        if (!isDragSelection && !isMultiClickSelection)
            return;

        IntPtr fg = Win32Native.GetForegroundWindow();
        if (fg == IntPtr.Zero || _isOverlayWindow(fg))
            return;

        if (cfg.IgnoreFullscreenApps && Win32Native.IsWindowFullscreen(fg))
            return;

        string? procName = Win32Native.GetProcessName(fg);
        if (!string.IsNullOrEmpty(procName) &&
            cfg.ExcludedProcesses.Any(ex => string.Equals(ex, procName, StringComparison.OrdinalIgnoreCase)))
        {
            return;
        }

        // Anchor pill at the horizontal midpoint for drag selections, or cursor point for double-click
        int anchorX = isDragSelection ? (_mouseDownPoint.X + pt.X) / 2 : pt.X;
        int anchorY = isDragSelection ? Math.Min(_mouseDownPoint.Y, pt.Y) : pt.Y;

        ScheduleCapture(anchorX, anchorY, fg, cfg);
    }

    private void ScheduleCapture(int anchorX, int anchorY, IntPtr sourceWindow, AppConfig cfg)
    {
        _pendingCaptureCts?.Cancel();
        var cts = new CancellationTokenSource();
        _pendingCaptureCts = cts;
        var ct = cts.Token;

        _ = Task.Run(async () =>
        {
            try
            {
                // Brief settle delay so target app commits its text selection
                await Task.Delay(75, ct);

                // 1. Try zero-clipboard UI Automation first
                string? selected = TryGetSelectionViaUia();

                // 2. Fallback to safe Ctrl+C with clipboard sequence verification & restore
                if (string.IsNullOrWhiteSpace(selected))
                {
                    selected = await ClipboardHelper.CaptureSelectionViaCopyAsync(cfg.PreserveClipboard, ct);
                }

                if (ct.IsCancellationRequested || string.IsNullOrWhiteSpace(selected))
                    return;

                string trimmed = selected.Trim();
                if (trimmed.Length < cfg.MinSelectionChars || trimmed.Length > cfg.MaxSelectionChars)
                    return;

                SelectionCaptured?.Invoke(this, new SelectionCapturedEventArgs(trimmed, anchorX, anchorY, sourceWindow));
            }
            catch (OperationCanceledException)
            {
                // Superseded by newer click/gesture
            }
            catch
            {
                // Keep background detector resilient
            }
        }, ct);
    }

    private static string? TryGetSelectionViaUia()
    {
        try
        {
            var focused = AutomationElement.FocusedElement;
            if (focused == null) return null;

            if (focused.TryGetCurrentPattern(TextPattern.Pattern, out object? patternObj) &&
                patternObj is TextPattern textPattern)
            {
                var ranges = textPattern.GetSelection();
                if (ranges is { Length: > 0 })
                {
                    string text = ranges[0].GetText(6500);
                    if (!string.IsNullOrWhiteSpace(text))
                        return text;
                }
            }
        }
        catch
        {
            // Many Chromium / Electron / PDF apps throw or don't expose TextPattern
        }
        return null;
    }

    private bool IsPointInOwnProcess(Win32Native.POINT pt)
    {
        IntPtr hwnd = Win32Native.WindowFromPoint(pt);
        return hwnd != IntPtr.Zero && _isOverlayWindow(hwnd);
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        Stop();
        _pendingCaptureCts?.Dispose();
    }
}
