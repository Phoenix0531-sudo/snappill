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
        EnabledCheck.IsChecked = _config.Enabled;
        StartupCheck.IsChecked = _config.StartWithWindows;
        PreserveClipCheck.IsChecked = _config.PreserveClipboard;
        IgnoreFullscreenCheck.IsChecked = _config.IgnoreFullscreenApps;
        ExcludedBox.Text = string.Join(", ", _config.ExcludedProcesses);

        var preset = ConfigManager.GetPreset(_config.AiProvider);
        ProviderCombo.SelectedItem = preset;
        EndpointBox.Text = _config.AiEndpoint;
        PopulateModelList(preset.SuggestedModels, _config.AiModel);
        ApiKeyBox.Password = _config.AiApiKey;
        CustomPromptBox.Text = _config.CustomSystemPrompt;

        SaveBtn.Content = L.Save;
        CancelBtn.Content = L.Cancel;
        TestAiBtn.Content = L.TestAi;
    }

    private void PopulateModelList(IEnumerable<string> models, string? selectedModel)
    {
        var items = models.Distinct(StringComparer.OrdinalIgnoreCase).ToList();
        if (!string.IsNullOrWhiteSpace(selectedModel) && !items.Contains(selectedModel, StringComparer.OrdinalIgnoreCase))
        {
            items.Insert(0, selectedModel);
        }
        ModelCombo.ItemsSource = items;
        ModelCombo.Text = !string.IsNullOrWhiteSpace(selectedModel)
            ? selectedModel
            : (items.FirstOrDefault() ?? string.Empty);
    }

    private void ProviderCombo_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        if (_isInitializing) return;
        if (ProviderCombo.SelectedItem is AiProviderPreset preset)
        {
            EndpointBox.Text = preset.DefaultEndpoint;
            PopulateModelList(preset.SuggestedModels, preset.DefaultModel);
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
                string current = ModelCombo.Text.Trim();
                PopulateModelList(fetched, fetched.Contains(current) ? current : fetched[0]);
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
            StartWithWindows = StartupCheck.IsChecked == true,
            PreserveClipboard = PreserveClipCheck.IsChecked == true,
            IgnoreFullscreenApps = IgnoreFullscreenCheck.IsChecked == true,
            ExcludedProcesses = excluded,
            AiProvider = preset.Kind,
            AiEndpoint = EndpointBox.Text.Trim(),
            AiModel = ModelCombo.Text.Trim(),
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

    private void CancelBtn_Click(object sender, RoutedEventArgs e) => Close();

    private void GithubBtn_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            Process.Start(new ProcessStartInfo("https://github.com/hoangquocviet-dev/snappill") { UseShellExecute = true });
        }
        catch { }
    }
}
