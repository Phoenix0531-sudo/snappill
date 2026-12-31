using WpfApp = System.Windows.Application;
using WpfClipboard = System.Windows.Clipboard;

namespace SnapPill.Native;

public static class ClipboardHelper
{
    public static string? TryGetTextSafe()
    {
        try
        {
            return WpfApp.Current.Dispatcher.Invoke(() =>
                WpfClipboard.ContainsText() ? WpfClipboard.GetText() : null);
        }
        catch
        {
            return null;
        }
    }

    public static bool TrySetTextSafe(string text)
    {
        for (int i = 0; i < 4; i++)
        {
            try
            {
                WpfApp.Current.Dispatcher.Invoke(() => WpfClipboard.SetDataObject(text, true));
                return true;
            }
            catch
            {
                Thread.Sleep(25);
            }
        }
        return false;
    }

    public static async Task<string?> CaptureSelectionViaCopyAsync(bool preserveClipboard, CancellationToken ct)
    {
        // Don't fire synthetic Ctrl+C if user is holding Shift/Alt/Win
        if (Win32Native.IsKeyDown(Win32Native.VK_MENU) ||
            Win32Native.IsKeyDown(Win32Native.VK_LWIN) ||
            Win32Native.IsKeyDown(Win32Native.VK_RWIN))
        {
            return null;
        }

        string? previousText = null;
        bool hadText = false;
        if (preserveClipboard)
        {
            previousText = TryGetTextSafe();
            hadText = previousText != null;
        }

        uint seqBefore = Win32Native.GetClipboardSequenceNumber();
        Win32Native.SendCtrlCombo(Win32Native.VK_C);

        bool changed = false;
        for (int i = 0; i < 12; i++)
        {
            ct.ThrowIfCancellationRequested();
            await Task.Delay(15, ct);
            if (Win32Native.GetClipboardSequenceNumber() != seqBefore)
            {
                changed = true;
                break;
            }
        }

        if (!changed)
            return null;

        string? captured = TryGetTextSafe();

        if (preserveClipboard && hadText && previousText != null && previousText != captured)
        {
            await Task.Delay(35, ct);
            if (!ct.IsCancellationRequested)
            {
                TrySetTextSafe(previousText);
            }
        }

        return captured;
    }

    public static async Task ReplaceSelectionAsync(IntPtr targetWindow, string replacementText)
    {
        if (!TrySetTextSafe(replacementText))
            return;

        if (targetWindow != IntPtr.Zero)
        {
            Win32Native.SetForegroundWindow(targetWindow);
            await Task.Delay(60);
        }

        Win32Native.SendCtrlCombo(Win32Native.VK_V);
    }
}
