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

    public static readonly IReadOnlyList<AiProviderPreset> Presets =
    [
        new(
            AiProviderKind.Ollama,
            "Ollama (Local - Free)",
            "http://localhost:11434/v1/chat/completions",
            "qwen2.5:7b",
            false,
            [
                new("llama3.2:3b", "Tiết kiệm nhất (Nhẹ RAM ~2GB)", "Lightest (~2GB RAM)"),
                new("qwen2.5:7b", "Vừa vừa · Cân bằng (Khuyên dùng)", "Balanced (Recommended)"),
                new("qwen2.5:14b", "Nặng nhất · Mạnh nhất (~10GB RAM)", "Heaviest · Strongest (~10GB RAM)")
            ]),
        new(
            AiProviderKind.Gemini,
            "Google Gemini (BYOK)",
            "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
            "gemini-2.5-flash",
            true,
            [
                new("gemini-flash-lite-latest", "Tiết kiệm nhất (Nhanh)", "Cheapest · Fastest"),
                new("gemini-2.5-flash", "Vừa vừa · Cân bằng (Khuyên dùng)", "Balanced (Recommended)"),
                new("gemini-pro-latest", "Nặng nhất · Mạnh nhất", "Heaviest · Strongest")
            ]),
        new(
            AiProviderKind.OpenAI,
            "OpenAI (BYOK)",
            "https://api.openai.com/v1/chat/completions",
            "gpt-4o-mini",
            true,
            [
                new("gpt-4.1-nano", "Tiết kiệm nhất (Nhanh)", "Cheapest · Fastest"),
                new("gpt-4o-mini", "Vừa vừa · Cân bằng (Khuyên dùng)", "Balanced (Recommended)"),
                new("gpt-4o", "Nặng nhất · Mạnh nhất", "Heaviest · Strongest")
            ]),
        new(
            AiProviderKind.DeepSeek,
            "DeepSeek (BYOK)",
            "https://api.deepseek.com/v1/chat/completions",
            "deepseek-chat",
            true,
            [
                new("deepseek-chat", "Tiết kiệm · Vừa vừa (Khuyên dùng)", "Cheapest · Balanced (Recommended)"),
                new("deepseek-reasoner", "Nặng nhất · Suy luận sâu", "Heaviest · Deep Reasoning")
            ]),
        new(
            AiProviderKind.OpenRouter,
            "OpenRouter (BYOK)",
            "https://openrouter.ai/api/v1/chat/completions",
            "openai/gpt-4o-mini",
            true,
            [
                new("google/gemini-2.5-flash-lite", "Tiết kiệm nhất (Nhanh)", "Cheapest · Fastest"),
                new("openai/gpt-4o-mini", "Vừa vừa · Cân bằng (Khuyên dùng)", "Balanced (Recommended)"),
                new("anthropic/claude-3.5-sonnet", "Nặng nhất · Mạnh nhất", "Heaviest · Strongest")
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
