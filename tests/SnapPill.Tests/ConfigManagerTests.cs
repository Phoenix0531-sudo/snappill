using System.IO;
using SnapPill.Core;
using Xunit;

namespace SnapPill.Tests;

public class ConfigManagerTests
{
    [Fact]
    public void SaveAndLoad_RoundTripsAllProperties()
    {
        string tempFile = Path.Combine(Path.GetTempPath(), $"snappill_test_{Guid.NewGuid():N}.json");
        try
        {
            var cfg = new AppConfig
            {
                Enabled = false,
                Language = AppLanguage.English,
                Theme = AppTheme.Light,
                TargetTranslateLanguage = "ja",
                PreserveClipboard = false,
                AiProvider = AiProviderKind.Gemini,
                AiEndpoint = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
                AiModel = "gemini-2.5-flash",
                AiApiKey = "test-key-123",
                ExcludedProcesses = ["KeePass", "Valorant"]
            };

            ConfigManager.Save(cfg, tempFile);
            var loaded = ConfigManager.Load(tempFile);

            Assert.False(loaded.Enabled);
            Assert.Equal(AppLanguage.English, loaded.Language);
            Assert.Equal(AppTheme.Light, loaded.Theme);
            Assert.Equal("ja", loaded.TargetTranslateLanguage);
            Assert.False(loaded.PreserveClipboard);
            Assert.Equal(AiProviderKind.Gemini, loaded.AiProvider);
            Assert.Equal("gemini-2.5-flash", loaded.AiModel);
            Assert.Equal("test-key-123", loaded.AiApiKey);
            Assert.Equal(["KeePass", "Valorant"], loaded.ExcludedProcesses);
            Assert.True(loaded.HasConfiguredAi);
            Assert.Contains(ConfigManager.TranslateLanguages, l => l.Code == "auto");
            Assert.Contains(ConfigManager.TranslateLanguages, l => l.Code == "en");
            Assert.Contains(ConfigManager.TranslateLanguages, l => l.Code == "vi");
        }
        finally
        {
            if (File.Exists(tempFile)) File.Delete(tempFile);
        }
    }

    [Fact]
    public void Presets_ContainDefaultModelWithTierLabels()
    {
        foreach (var preset in ConfigManager.Presets)
        {
            Assert.NotEmpty(preset.SuggestedModels);
            Assert.Contains(preset.SuggestedModels, m => m.Id == preset.DefaultModel);
            Assert.All(preset.SuggestedModels, m =>
            {
                Assert.False(string.IsNullOrWhiteSpace(m.Id));
                Assert.False(string.IsNullOrWhiteSpace(m.NoteVi));
                Assert.False(string.IsNullOrWhiteSpace(m.NoteEn));
            });
        }
    }
}
