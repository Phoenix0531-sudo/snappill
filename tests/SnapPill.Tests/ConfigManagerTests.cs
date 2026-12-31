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
            Assert.False(loaded.PreserveClipboard);
            Assert.Equal(AiProviderKind.Gemini, loaded.AiProvider);
            Assert.Equal("gemini-2.5-flash", loaded.AiModel);
            Assert.Equal("test-key-123", loaded.AiApiKey);
            Assert.Equal(["KeePass", "Valorant"], loaded.ExcludedProcesses);
            Assert.True(loaded.HasConfiguredAi);
        }
        finally
        {
            if (File.Exists(tempFile)) File.Delete(tempFile);
        }
    }
}
