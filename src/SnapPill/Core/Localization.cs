namespace SnapPill.Core;

public static class L
{
    public static AppLanguage Current { get; set; } = AppLanguage.Vietnamese;

    public static string T(string vi, string en) =>
        Current == AppLanguage.Vietnamese ? vi : en;

    public static string CopyClean => T("Copy sạch", "Plain Copy");
    public static string Translate => T("Dịch", "Translate");
    public static string Search => T("Tìm", "Search");
    public static string OpenUrl => T("Mở link", "Open");
    public static string QrCode => T("Mã QR", "QR");
    public static string AiSummarize => T("Tóm tắt", "Summarize");
    public static string AiFixGrammar => T("Sửa văn", "Fix");
    public static string AiRewrite => T("Viết mượt", "Rewrite");
    public static string AiExplain => T("Giải thích", "Explain");
    public static string Replace => T("Thay thế", "Replace");
    public static string Copy => T("Sao chép", "Copy");
    public static string Copied => T("Đã copy!", "Copied!");
    public static string Close => T("Đóng", "Close");
    public static string Loading => T("Đang xử lý...", "Thinking...");
    public static string Settings => T("Cài đặt", "Settings");
    public static string Save => T("Lưu cài đặt", "Save Settings");
    public static string Cancel => T("Hủy", "Cancel");
    public static string TestAi => T("Kiểm tra AI", "Test AI");
    public static string TrayEnable => T("Đang bật SnapPill (Ctrl+Alt+P)", "SnapPill Enabled (Ctrl+Alt+P)");
    public static string TrayDisabled => T("Đang tạm tắt SnapPill (Ctrl+Alt+P)", "SnapPill Paused (Ctrl+Alt+P)");
    public static string TrayDemo => T("Mở khung thử nhanh", "Open Demo / Test");
    public static string TraySettings => T("Cài đặt...", "Settings...");
    public static string TrayExit => T("Thoát SnapPill", "Exit SnapPill");
    public static string AiNotConfiguredTitle => T("Chưa cấu hình AI", "AI Not Configured");
    public static string AiNotConfiguredHint => T(
        "Nút Dịch nhanh miễn phí luôn chạy sẵn không cần API key. Để dùng Tóm tắt / Sửa văn / Giải thích AI, hãy bật Ollama local hoặc nhập API key (OpenAI, Gemini, DeepSeek, OpenRouter) trong Cài đặt.",
        "Free Quick Translate works out of the box with no API key. For AI Summarize / Fix / Explain, start local Ollama or enter your BYOK API key (OpenAI, Gemini, DeepSeek, OpenRouter) in Settings.");
}
