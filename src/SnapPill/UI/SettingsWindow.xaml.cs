using System.Diagnostics;
using System.Windows;
using System.Windows.Media;
using SnapPill.Core;

namespace SnapPill.UI;

public partial class SettingsWindow : Window
{
    private readonly AppConfig _config;
    private bool _isInitializing = true;

    public event EventHandler<AppConfig>? ConfigSaved;

    public SettingsWindow(AppConfig currentConfig)
    {
        InitializeComponent();
        _config = currentConfig;

        LanguageCombo.ItemsSource = new[] { "Tiếng Việt", "English" };
        ThemeCombo.ItemsSource = new[] { "Dark", "Light" };
        ProviderCombo.ItemsSource = ConfigManager.Presets;
        ProviderCombo.DisplayMemberPath = nameof(AiProviderPreset.DisplayName);

        LoadIntoUi();
        _isInitializing = false;
    }

    private void LoadIntoUi()
    {
        LanguageCombo.SelectedIndex = _config.Language == AppLanguage.Vietnamese ? 0 : 1;
        ThemeCombo.SelectedIndex = _config.Theme == AppTheme.Dark ? 0 : 1;
        PopulateTranslateLanguages(_config.TargetTranslateLanguage);
        EnabledCheck.IsChecked = _config.Enabled;
        StartupCheck.IsChecked = _config.StartWithWindows;
        PreserveClipCheck.IsChecked = _config.PreserveClipboard;
        IgnoreFullscreenCheck.IsChecked = _config.IgnoreFullscreenApps;
        ExcludedBox.Text = string.Join(", ", _config.ExcludedProcesses);

        var preset = ConfigManager.GetPreset(_config.AiProvider);
        ProviderCombo.SelectedItem = preset;
        EndpointBox.Text = _config.AiEndpoint;
        PopulateModelList(preset, _config.AiModel);
        ApiKeyBox.Password = _config.AiApiKey;
        CustomPromptBox.Text = _config.CustomSystemPrompt;

        ApplyLocalizedLabels(_config.Language);
    }

    private void PopulateTranslateLanguages(string? selectedCode)
    {
        TranslateLangCombo.ItemsSource = null;
        TranslateLangCombo.ItemsSource = ConfigManager.TranslateLanguages;
        TranslateLangCombo.SelectedItem = ConfigManager.GetTranslateLanguage(selectedCode);
    }

    private void ApplyLocalizedLabels(AppLanguage lang)
    {
        L.Current = lang;
        Title = lang == AppLanguage.Vietnamese ? "SnapPill — Cài đặt" : "SnapPill — Settings";
        SubtitleText.Text = L.T(
            "Thanh công cụ nổi mã nguồn mở cho Windows & macOS (MIT)",
            "Open-source floating selection toolbar for Windows & macOS (MIT)");
        GeneralHeader.Text = L.T("Cài đặt chung", "General Settings");
        LangLabel.Text = L.T("Ngôn ngữ ứng dụng", "App Language");
        ThemeLabel.Text = L.T("Giao diện thanh Pill", "Pill Theme");
        TranslateLangLabel.Text = L.T("Ngôn ngữ phiên dịch khi bôi đen", "Translate Selected Text To");
        EnabledCheck.Content = L.T("Bật SnapPill (Phím tắt nhanh: Ctrl + Alt + P)", "Enable SnapPill (Toggle hotkey: Ctrl + Alt + P)");
        StartupCheck.Content = L.T("Tự khởi động cùng Windows", "Start automatically with Windows");
        PreserveClipCheck.Content = L.T("Giữ nguyên nội dung Clipboard cũ sau khi đọc vùng bôi đen", "Preserve previous Clipboard text after reading selection");
        IgnoreFullscreenCheck.Content = L.T("Tự động ẩn khi đang chạy game / ứng dụng toàn màn hình", "Auto-hide during fullscreen games / apps");
        ExcludedLabel.Text = L.T("Ứng dụng loại trừ (cách nhau bằng dấu phẩy, không gồm .exe)", "Excluded apps (comma-separated process names without .exe)");

        AiHeader.Text = L.T("AI Tùy chọn (Ollama Local hoặc BYOK API Key)", "Optional AI (Local Ollama or BYOK API Key)");
        AiDesc.Text = L.T(
            "Dịch nhanh, Copy sạch, Tính toán, Đổi tiền và Mã QR luôn miễn phí không cần API key. Cấu hình mục này để dùng Tóm tắt / Sửa văn / Giải thích bằng AI.",
            "Quick Translate, Plain Copy, Math, Currency, and QR Code are always free with no API key. Configure below for AI Summarize / Fix / Explain.");
        ProviderLabel.Text = L.T("Nhà cung cấp AI", "AI Provider");
        EndpointLabel.Text = L.T("Endpoint URL (tương thích OpenAI)", "Endpoint URL (OpenAI-compatible)");
        ModelLabel.Text = L.T("Chọn Model (có ghi chú mức tốn token — bấm ↻ để tải thêm từ API)", "Select Model (with token-cost hints — click ↻ to fetch from API)");
        ApiKeyLabel.Text = L.T("API Key (để trống nếu dùng Ollama)", "API Key (leave blank for local Ollama)");
        CustomPromptLabel.Text = L.T("Ghi chú thêm cho AI (tuỳ chọn)", "Extra AI Instructions (optional)");

        SaveBtn.Content = L.Save;
        CancelBtn.Content = L.Cancel;
        TestAiBtn.Content = L.TestAi;

        // Refresh dropdown display labels in the newly selected language
        string curTranslateCode = (TranslateLangCombo.SelectedItem as TranslateLanguageOption)?.Code ?? _config.TargetTranslateLanguage;
        PopulateTranslateLanguages(curTranslateCode);
        if (ProviderCombo.SelectedItem is AiProviderPreset preset)
        {
            PopulateModelList(preset, GetSelectedModelId());
        }
    }

    private void LanguageCombo_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        if (_isInitializing) return;
        var selectedLang = LanguageCombo.SelectedIndex == 0 ? AppLanguage.Vietnamese : AppLanguage.English;
        ApplyLocalizedLabels(selectedLang);
    }

    private void PopulateModelList(AiProviderPreset preset, string? selectedModelId)
    {
        ModelCombo.IsEditable = preset.Kind == AiProviderKind.Custom;
        var items = preset.SuggestedModels.ToList();
        if (!string.IsNullOrWhiteSpace(selectedModelId) &&
            !items.Any(m => string.Equals(m.Id, selectedModelId, StringComparison.OrdinalIgnoreCase)))
        {
            items.Insert(0, new ModelOption(selectedModelId, "Đã lưu", "Saved"));
        }

        ModelCombo.ItemsSource = items;
        var match = items.FirstOrDefault(m => string.Equals(m.Id, selectedModelId, StringComparison.OrdinalIgnoreCase))
                    ?? items.FirstOrDefault(m => string.Equals(m.Id, preset.DefaultModel, StringComparison.OrdinalIgnoreCase))
                    ?? items.FirstOrDefault();
        ModelCombo.SelectedItem = match;
        if (ModelCombo.IsEditable && match != null)
        {
            ModelCombo.Text = match.Id;
        }
    }

    private string GetSelectedModelId()
    {
        if (ModelCombo.SelectedItem is ModelOption opt)
            return opt.Id.Trim();

        string raw = ModelCombo.Text.Trim();
        int paren = raw.IndexOf(" (", StringComparison.Ordinal);
        if (paren > 0) return raw[..paren].Trim();
        int sep = raw.IndexOf(" — ", StringComparison.Ordinal);
        return sep > 0 ? raw[..sep].Trim() : raw;
    }

    private void ProviderCombo_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        if (_isInitializing) return;
        if (ProviderCombo.SelectedItem is AiProviderPreset preset)
        {
            EndpointBox.Text = preset.DefaultEndpoint;
            PopulateModelList(preset, preset.DefaultModel);
        }
    }

    private async void RefreshModelsBtn_Click(object sender, RoutedEventArgs e)
    {
        RefreshModelsBtn.IsEnabled = false;
        TestStatusText.Foreground = System.Windows.Media.Brushes.LightGray;
        TestStatusText.Text = L.T("Đang tải danh sách model...", "Fetching models...");
        try
        {
            var draft = BuildDraftConfig();
            var fetched = await AiClient.FetchModelsAsync(draft);
            if (fetched.Count > 0)
            {
                var preset = ProviderCombo.SelectedItem as AiProviderPreset ?? ConfigManager.Presets[0];
                var merged = new List<ModelOption>(preset.SuggestedModels);
                foreach (string id in fetched)
                {
                    if (!merged.Any(m => string.Equals(m.Id, id, StringComparison.OrdinalIgnoreCase)))
                    {
                        merged.Add(new ModelOption(id, "", ""));
                    }
                }
                string currentId = GetSelectedModelId();
                ModelCombo.ItemsSource = merged;
                ModelCombo.SelectedItem = merged.FirstOrDefault(m => string.Equals(m.Id, currentId, StringComparison.OrdinalIgnoreCase)) ?? merged[0];
                TestStatusText.Foreground = new SolidColorBrush(System.Windows.Media.Color.FromRgb(134, 239, 172));
                TestStatusText.Text = L.T($"Đã tải {fetched.Count} model!", $"Loaded {fetched.Count} models!");
            }
            else
            {
                TestStatusText.Foreground = new SolidColorBrush(System.Windows.Media.Color.FromRgb(252, 165, 165));
                TestStatusText.Text = L.T("Không tải được danh sách (kiểm tra API key / Ollama).", "Could not load models (check API key / Ollama).");
            }
        }
        catch (Exception ex)
        {
            TestStatusText.Foreground = new SolidColorBrush(System.Windows.Media.Color.FromRgb(252, 165, 165));
            TestStatusText.Text = ex.Message.Length > 80 ? ex.Message[..80] + "..." : ex.Message;
        }
        finally
        {
            RefreshModelsBtn.IsEnabled = true;
        }
    }

    private AppConfig BuildDraftConfig()
    {
        var preset = ProviderCombo.SelectedItem as AiProviderPreset ?? ConfigManager.Presets[0];
        var excluded = ExcludedBox.Text
            .Split([',', ';'], StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .Select(p => p.EndsWith(".exe", StringComparison.OrdinalIgnoreCase) ? p[..^4] : p)
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .ToList();

        return new AppConfig
        {
            Enabled = EnabledCheck.IsChecked == true,
            Language = LanguageCombo.SelectedIndex == 0 ? AppLanguage.Vietnamese : AppLanguage.English,
            Theme = ThemeCombo.SelectedIndex == 0 ? AppTheme.Dark : AppTheme.Light,
            TargetTranslateLanguage = (TranslateLangCombo.SelectedItem as TranslateLanguageOption)?.Code ?? "auto",
            StartWithWindows = StartupCheck.IsChecked == true,
            PreserveClipboard = PreserveClipCheck.IsChecked == true,
            IgnoreFullscreenApps = IgnoreFullscreenCheck.IsChecked == true,
            ExcludedProcesses = excluded,
            AiProvider = preset.Kind,
            AiEndpoint = EndpointBox.Text.Trim(),
            AiModel = GetSelectedModelId(),
            AiApiKey = ApiKeyBox.Password.Trim(),
            CustomSystemPrompt = CustomPromptBox.Text.Trim()
        };
    }

    private async void TestAiBtn_Click(object sender, RoutedEventArgs e)
    {
        TestAiBtn.IsEnabled = false;
        TestStatusText.Foreground = System.Windows.Media.Brushes.LightGray;
        TestStatusText.Text = L.Loading;

        try
        {
            var draft = BuildDraftConfig();
            string reply = await AiClient.TestConnectionAsync(draft);
            TestStatusText.Foreground = new SolidColorBrush(System.Windows.Media.Color.FromRgb(134, 239, 172));
            TestStatusText.Text = reply.Length > 60 ? reply[..60] + "..." : reply;
        }
        catch (Exception ex)
        {
            TestStatusText.Foreground = new SolidColorBrush(System.Windows.Media.Color.FromRgb(252, 165, 165));
            TestStatusText.Text = ex.Message.Length > 85 ? ex.Message[..85] + "..." : ex.Message;
        }
        finally
        {
            TestAiBtn.IsEnabled = true;
        }
    }

    private void SaveBtn_Click(object sender, RoutedEventArgs e)
    {
        var updated = BuildDraftConfig();
        ConfigManager.Save(updated);
        ConfigManager.ApplyStartupRegistry(updated.StartWithWindows);
        ConfigSaved?.Invoke(this, updated);
        Close();
    }

    private void CancelBtn_Click(object sender, RoutedEventArgs e)
    {
        L.Current = _config.Language;
        Close();
    }

    private void GithubBtn_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            Process.Start(new ProcessStartInfo("https://github.com/hoangquocviet-dev/snappill") { UseShellExecute = true });
        }
        catch { }
    }
}
