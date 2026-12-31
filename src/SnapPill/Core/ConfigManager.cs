using System.IO;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.Win32;

namespace SnapPill.Core;

public static class ConfigManager
{
    private const string StartupRegPath = @"Software\Microsoft\Windows\CurrentVersion\Run";
    private const string StartupValueName = "SnapPill";

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = true,
        Converters = { new JsonStringEnumConverter() }
    };

    public static readonly IReadOnlyList<TranslateLanguageOption> TranslateLanguages =
    [
        new("auto", "Tự động (Anh ↔ Việt)", "Auto (English ↔ Vietnamese)", "Auto"),
        new("vi", "Tiếng Việt (Vietnamese)", "Vietnamese (Tiếng Việt)", "Vietnamese"),
        new("en", "Tiếng Anh (English)", "English", "English"),
        new("ja", "Tiếng Nhật (Japanese)", "Japanese (日本語)", "Japanese"),
        new("ko", "Tiếng Hàn (Korean)", "Korean (한국어)", "Korean"),
        new("zh-CN", "Tiếng Trung (Chinese)", "Chinese Simplified (简体中文)", "Simplified Chinese"),
        new("fr", "Tiếng Pháp (French)", "French (Français)", "French"),
        new("de", "Tiếng Đức (German)", "German (Deutsch)", "German"),
        new("es", "Tiếng Tây Ban Nha (Spanish)", "Spanish (Español)", "Spanish")
    ];

    public static TranslateLanguageOption GetTranslateLanguage(string? code) =>
        TranslateLanguages.FirstOrDefault(l => string.Equals(l.Code, code, StringComparison.OrdinalIgnoreCase))
        ?? TranslateLanguages[0];

    public static readonly IReadOnlyList<AiProviderPreset> Presets =
    [
        new(
            AiProviderKind.Ollama,
            "Ollama (Local - Free)",
            "http://localhost:11434/v1/chat/completions",
            "qwen2.5:7b",
            false,
            [
                new("llama3.2:1b", "Siêu nhẹ · ~1GB RAM", "Ultra Light · ~1GB RAM"),
                new("llama3.2:3b", "Tiết kiệm nhất · ~2GB RAM", "Lightest · ~2GB RAM"),
                new("gemma3:4b", "Nhanh · Nhẹ · ~3GB RAM", "Fast · Light · ~3GB RAM"),
                new("qwen2.5:7b", "Vừa vừa · Khuyên dùng · ~5GB RAM", "Balanced · Recommended · ~5GB RAM"),
                new("mistral:7b", "Vừa vừa · ~5GB RAM", "Balanced · ~5GB RAM"),
                new("deepseek-r1:8b", "Suy luận · ~6GB RAM", "Reasoning · ~6GB RAM"),
                new("qwen2.5:14b", "Nặng nhất · Mạnh nhất · ~10GB RAM", "Heaviest · Strongest · ~10GB RAM")
            ]),
        new(
            AiProviderKind.Gemini,
            "Google Gemini (BYOK)",
            "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
            "gemini-2.5-flash",
            true,
            [
                new("gemini-flash-lite-latest", "Tiết kiệm nhất · Ít tốn token", "Cheapest · Lowest token cost"),
                new("gemini-3.5-flash-lite", "Nhanh · Tiết kiệm token", "Fast · Low token cost"),
                new("gemini-3.1-flash-lite", "Nhanh · Tiết kiệm token", "Fast · Low token cost"),
                new("gemini-2.5-flash", "Vừa vừa · Khuyên dùng", "Balanced · Recommended"),
                new("gemini-flash-latest", "Vừa vừa · Bản Flash mới nhất", "Balanced · Latest Flash"),
                new("gemini-3-flash-preview", "Cân bằng · Thế hệ mới", "Balanced · Preview"),
                new("gemini-3.5-flash", "Cân bằng · Thế hệ mới", "Balanced · Next-gen"),
                new("gemini-pro-latest", "Mạnh nhất · Tốn nhiều token", "Strongest · High token cost"),
                new("gemini-3.1-pro-preview", "Nặng nhất · Rất tốn token", "Heaviest · Very high token cost")
            ]),
        new(
            AiProviderKind.OpenAI,
            "OpenAI (BYOK)",
            "https://api.openai.com/v1/chat/completions",
            "gpt-4o-mini",
            true,
            [
                new("gpt-4.1-nano", "Tiết kiệm nhất · Ít tốn token", "Cheapest · Lowest token cost"),
                new("gpt-4o-mini", "Vừa vừa · Khuyên dùng", "Balanced · Recommended"),
                new("gpt-4.1-mini", "Vừa vừa · Nhanh", "Balanced · Fast"),
                new("gpt-4o", "Mạnh · Tốn nhiều token", "Strong · High token cost"),
                new("gpt-4.1", "Mạnh · Tốn nhiều token", "Strong · High token cost"),
                new("o4-mini", "Suy luận · Tốn nhiều token", "Reasoning · High token cost"),
                new("o3", "Nặng nhất · Rất tốn token", "Heaviest · Very high token cost")
            ]),
        new(
            AiProviderKind.DeepSeek,
            "DeepSeek (BYOK)",
            "https://api.deepseek.com/v1/chat/completions",
            "deepseek-chat",
            true,
            [
                new("deepseek-chat", "Tiết kiệm · Vừa vừa · Khuyên dùng", "Cheapest · Balanced · Recommended"),
                new("deepseek-reasoner", "Nặng nhất · Tốn nhiều token suy luận", "Heaviest · High reasoning token cost")
            ]),
        new(
            AiProviderKind.OpenRouter,
            "OpenRouter (BYOK)",
            "https://openrouter.ai/api/v1/chat/completions",
            "openai/gpt-4o-mini",
            true,
            [
                new("google/gemini-2.5-flash-lite", "Tiết kiệm nhất · Ít tốn token", "Cheapest · Lowest token cost"),
                new("deepseek/deepseek-chat-v3-0324:free", "Miễn phí · Nhanh", "Free · Fast"),
                new("meta-llama/llama-3.3-70b-instruct:free", "Miễn phí · Ổn định", "Free · Reliable"),
                new("openai/gpt-4o-mini", "Vừa vừa · Khuyên dùng", "Balanced · Recommended"),
                new("google/gemini-2.5-flash", "Vừa vừa · Nhanh", "Balanced · Fast"),
                new("anthropic/claude-3.5-haiku", "Nhanh · Ít tốn token", "Fast · Low token cost"),
                new("anthropic/claude-3.5-sonnet", "Mạnh nhất · Tốn nhiều token", "Strongest · High token cost"),
                new("openai/gpt-4o", "Nặng nhất · Tốn nhiều token", "Heaviest · High token cost")
            ]),
        new(
            AiProviderKind.Custom,
            "Custom OpenAI-Compatible",
            "http://localhost:1234/v1/chat/completions",
            "local-model",
            false,
            [
                new("local-model", "Tự chọn / Custom", "Custom Model")
            ])
    ];

    public static string DefaultConfigPath =>
        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "SnapPill", "config.json");

    public static AiProviderPreset GetPreset(AiProviderKind kind) =>
        Presets.FirstOrDefault(p => p.Kind == kind) ?? Presets[0];

    public static AppConfig Load(string? path = null)
    {
        string target = path ?? DefaultConfigPath;
        try
        {
            if (File.Exists(target))
            {
                string json = File.ReadAllText(target);
                var loaded = JsonSerializer.Deserialize<AppConfig>(json, JsonOptions);
                if (loaded != null)
                {
                    loaded.ExcludedProcesses ??= [];
                    return loaded;
                }
            }
        }
        catch
        {
            // Fall back to defaults on corrupted config
        }
        return new AppConfig();
    }

    public static void Save(AppConfig config, string? path = null)
    {
        string target = path ?? DefaultConfigPath;
        string? dir = Path.GetDirectoryName(target);
        if (!string.IsNullOrEmpty(dir))
            Directory.CreateDirectory(dir);

        string json = JsonSerializer.Serialize(config, JsonOptions);
        File.WriteAllText(target, json);
    }

    public static void ApplyStartupRegistry(bool enable)
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(StartupRegPath, writable: true);
            if (key == null) return;

            if (enable)
            {
                string? exePath = Environment.ProcessPath;
                if (!string.IsNullOrEmpty(exePath))
                {
                    key.SetValue(StartupValueName, $"\"{exePath}\"");
                }
            }
            else
            {
                key.DeleteValue(StartupValueName, throwOnMissingValue: false);
            }
        }
        catch
        {
            // Ignore registry permission issues
        }
    }
}
