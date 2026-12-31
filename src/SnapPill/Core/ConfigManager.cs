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
            ["qwen2.5:7b", "llama3.2:3b", "gemma3:4b", "mistral:7b", "deepseek-r1:8b"]),
        new(
            AiProviderKind.Gemini,
            "Google Gemini (BYOK)",
            "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
            "gemini-2.5-flash",
            true,
            ["gemini-2.5-flash", "gemini-2.5-flash-lite", "gemini-2.5-pro", "gemini-2.0-flash"]),
        new(
            AiProviderKind.OpenAI,
            "OpenAI (BYOK)",
            "https://api.openai.com/v1/chat/completions",
            "gpt-4o-mini",
            true,
            ["gpt-4o-mini", "gpt-4.1-mini", "gpt-4.1-nano", "gpt-4o", "o4-mini"]),
        new(
            AiProviderKind.DeepSeek,
            "DeepSeek (BYOK)",
            "https://api.deepseek.com/v1/chat/completions",
            "deepseek-chat",
            true,
            ["deepseek-chat", "deepseek-reasoner"]),
        new(
            AiProviderKind.OpenRouter,
            "OpenRouter (BYOK)",
            "https://openrouter.ai/api/v1/chat/completions",
            "openai/gpt-4o-mini",
            true,
            ["openai/gpt-4o-mini", "google/gemini-2.5-flash", "anthropic/claude-3.5-haiku", "deepseek/deepseek-chat-v3-0324:free", "meta-llama/llama-3.3-70b-instruct:free"]),
        new(
            AiProviderKind.Custom,
            "Custom OpenAI-Compatible",
            "http://localhost:1234/v1/chat/completions",
            "local-model",
            false,
            ["local-model"])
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
