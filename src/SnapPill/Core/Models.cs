namespace SnapPill.Core;

public enum AppLanguage
{
    Vietnamese,
    English
}

public enum AppTheme
{
    Dark,
    Light
}

public enum AiProviderKind
{
    Ollama,
    OpenAI,
    Gemini,
    DeepSeek,
    OpenRouter,
    Custom
}

public enum AiActionType
{
    Translate,
    Summarize,
    FixGrammar,
    RewriteProfessional,
    Explain
}

public sealed class AppConfig
{
    public bool Enabled { get; set; } = true;
    public AppLanguage Language { get; set; } = AppLanguage.Vietnamese;
    public AppTheme Theme { get; set; } = AppTheme.Dark;
    public bool StartWithWindows { get; set; } = false;
    public bool PreserveClipboard { get; set; } = true;
    public bool IgnoreFullscreenApps { get; set; } = true;
    public int MinSelectionChars { get; set; } = 2;
    public int MaxSelectionChars { get; set; } = 6000;
    public string TargetTranslateLanguage { get; set; } = "auto";

    // AI BYOK / Local Ollama settings
    public AiProviderKind AiProvider { get; set; } = AiProviderKind.Ollama;
    public string AiEndpoint { get; set; } = "http://localhost:11434/v1/chat/completions";
    public string AiModel { get; set; } = "qwen2.5:7b";
    public string AiApiKey { get; set; } = "";
    public string CustomSystemPrompt { get; set; } = "";

    // Process names (without .exe) where SnapPill should stay silent
    public List<string> ExcludedProcesses { get; set; } =
    [
        "KeePass",
        "KeePassXC",
        "1Password",
        "Bitwarden",
        "mstsc",
        "Taskmgr",
        "SnippingTool",
        "ScreenClippingHost"
    ];

    public bool HasConfiguredAi =>
        AiProvider == AiProviderKind.Ollama
            ? !string.IsNullOrWhiteSpace(AiEndpoint) && !string.IsNullOrWhiteSpace(AiModel)
            : !string.IsNullOrWhiteSpace(AiApiKey) && !string.IsNullOrWhiteSpace(AiEndpoint) && !string.IsNullOrWhiteSpace(AiModel);
}

public sealed record TranslateLanguageOption(
    string Code,
    string LabelVi,
    string LabelEn,
    string EnglishPromptName)
{
    public string DisplayLabel => L.Current == AppLanguage.Vietnamese ? LabelVi : LabelEn;
    public override string ToString() => DisplayLabel;
}

public sealed record ModelOption(
    string Id,
    string NoteVi,
    string NoteEn)
{
    public string DisplayLabel => string.IsNullOrWhiteSpace(NoteVi)
        ? Id
        : $"{Id} ({(L.Current == AppLanguage.Vietnamese ? NoteVi : NoteEn)})";

    public override string ToString() => DisplayLabel;
}

public sealed record AiProviderPreset(
    AiProviderKind Kind,
    string DisplayName,
    string DefaultEndpoint,
    string DefaultModel,
    bool RequiresApiKey,
    IReadOnlyList<ModelOption> SuggestedModels);

public sealed record SmartChipInfo(
    string Label,
    string CopyValue,
    string? HexColorPreview = null,
    string? Tooltip = null);

public sealed class SmartAnalysisResult
{
    public string OriginalText { get; init; } = string.Empty;
    public string CleanText { get; init; } = string.Empty;
    public bool IsUrl { get; init; }
    public string? NormalizedUrl { get; init; }
    public bool IsEmail { get; init; }
    public bool IsVietnamese { get; init; }
    public bool LooksLikeCode { get; init; }
    public SmartChipInfo? InstantChip { get; init; }
}
