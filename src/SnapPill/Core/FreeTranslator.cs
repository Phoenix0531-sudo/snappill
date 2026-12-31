using System.Net.Http;
using System.Text;
using System.Text.Json;

namespace SnapPill.Core;

/// <summary>
/// Zero-setup free translation for instant EN <-> VI (and auto-detected languages)
/// without requiring any API key.
/// </summary>
public static class FreeTranslator
{
    private static readonly HttpClient Http = new()
    {
        Timeout = TimeSpan.FromSeconds(10)
    };

    public static async Task<(string TranslatedText, string DirectionLabel)> TranslateAutoAsync(
        string text,
        bool looksVietnamese,
        string targetPreference = "auto",
        CancellationToken ct = default)
    {
        string targetLang;
        string dirLabel;
        string sourceHint;

        if (string.IsNullOrWhiteSpace(targetPreference) ||
            string.Equals(targetPreference, "auto", StringComparison.OrdinalIgnoreCase))
        {
            targetLang = looksVietnamese ? "en" : "vi";
            dirLabel = looksVietnamese ? "VI → EN" : "AUTO → VI";
            sourceHint = looksVietnamese ? "vi" : "en";
        }
        else
        {
            targetLang = targetPreference.Trim();
            dirLabel = $"AUTO → {targetLang.ToUpperInvariant()}";
            sourceHint = looksVietnamese ? "vi" : "en";
        }

        string? result = await TryGoogleGtxAsync(text, targetLang, ct)
                         ?? await TryMyMemoryAsync(text, sourceHint, targetLang, ct);

        if (string.IsNullOrWhiteSpace(result))
        {
            throw new InvalidOperationException(L.T(
                "Không thể kết nối dịch vụ dịch miễn phí. Kiểm tra mạng hoặc bật AI BYOK trong Cài đặt.",
                "Could not reach free translation service. Check your internet or configure BYOK AI in Settings."));
        }

        return (result.Trim(), dirLabel);
    }

    private static async Task<string?> TryGoogleGtxAsync(string text, string targetLang, CancellationToken ct)
    {
        try
        {
            string url = $"https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl={Uri.EscapeDataString(targetLang)}&dt=t&q={Uri.EscapeDataString(text)}";
            using var req = new HttpRequestMessage(HttpMethod.Get, url);
            req.Headers.UserAgent.ParseAdd("Mozilla/5.0");

            using var resp = await Http.SendAsync(req, ct);
            if (!resp.IsSuccessStatusCode) return null;

            string json = await resp.Content.ReadAsStringAsync(ct);
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.ValueKind != JsonValueKind.Array || doc.RootElement.GetArrayLength() == 0)
                return null;

            var segments = doc.RootElement[0];
            if (segments.ValueKind != JsonValueKind.Array) return null;

            var sb = new StringBuilder();
            foreach (var seg in segments.EnumerateArray())
            {
                if (seg.ValueKind == JsonValueKind.Array && seg.GetArrayLength() > 0 && seg[0].ValueKind == JsonValueKind.String)
                {
                    sb.Append(seg[0].GetString());
                }
            }
            return sb.ToString();
        }
        catch
        {
            return null;
        }
    }

    private static async Task<string?> TryMyMemoryAsync(string text, string sourceLang, string targetLang, CancellationToken ct)
    {
        try
        {
            if (text.Length > 500) return null;
            string url = $"https://api.mymemory.translated.net/get?q={Uri.EscapeDataString(text)}&langpair={sourceLang}|{targetLang}";
            using var resp = await Http.GetAsync(url, ct);
            if (!resp.IsSuccessStatusCode) return null;

            string json = await resp.Content.ReadAsStringAsync(ct);
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.TryGetProperty("responseData", out var data) &&
                data.TryGetProperty("translatedText", out var translated))
            {
                return translated.GetString();
            }
        }
        catch
        {
            // Ignore fallback error
        }
        return null;
    }
}
