using System.Net.Http;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;

namespace SnapPill.Core;

public static class AiClient
{
    private static readonly HttpClient Http = new()
    {
        Timeout = TimeSpan.FromSeconds(45)
    };

    public static async Task<string> RunActionAsync(
        AppConfig config,
        AiActionType action,
        string text,
        bool isVietnamese,
        CancellationToken ct = default)
    {
        if (!config.HasConfiguredAi)
        {
            throw new InvalidOperationException(L.AiNotConfiguredHint);
        }

        string systemPrompt = BuildSystemPrompt(action, isVietnamese, config.Language, config.TargetTranslateLanguage, config.CustomSystemPrompt);
        return await SendChatCompletionAsync(config, systemPrompt, text, ct);
    }

    public static async Task<string> TestConnectionAsync(AppConfig config, CancellationToken ct = default)
    {
        if (!config.HasConfiguredAi)
            throw new InvalidOperationException(L.AiNotConfiguredHint);

        return await SendChatCompletionAsync(
            config,
            "Reply with exactly: OK - SnapPill AI Connected.",
            "Ping",
            ct);
    }

    public static async Task<List<string>> FetchModelsAsync(AppConfig config, CancellationToken ct = default)
    {
        string endpoint = config.AiEndpoint.Trim();
        if (string.IsNullOrWhiteSpace(endpoint))
            return [];

        // Derive OpenAI-compatible /models endpoint from /chat/completions
        string modelsUrl = endpoint.EndsWith("/chat/completions", StringComparison.OrdinalIgnoreCase)
            ? endpoint[..^"/chat/completions".Length] + "/models"
            : endpoint.TrimEnd('/') + "/models";

        using var req = new HttpRequestMessage(HttpMethod.Get, modelsUrl);
        if (!string.IsNullOrWhiteSpace(config.AiApiKey))
        {
            req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", config.AiApiKey.Trim());
        }

        using var resp = await Http.SendAsync(req, ct);
        if (!resp.IsSuccessStatusCode)
            return [];

        string body = await resp.Content.ReadAsStringAsync(ct);
        using var doc = JsonDocument.Parse(body);
        var list = new List<string>();
        if (doc.RootElement.TryGetProperty("data", out var data) && data.ValueKind == JsonValueKind.Array)
        {
            foreach (var item in data.EnumerateArray())
            {
                if (item.TryGetProperty("id", out var idProp) && idProp.ValueKind == JsonValueKind.String)
                {
                    string id = idProp.GetString() ?? "";
                    if (id.StartsWith("models/", StringComparison.OrdinalIgnoreCase))
                        id = id["models/".Length..];
                    if (!string.IsNullOrWhiteSpace(id) && IsLikelyChatModel(id))
                        list.Add(id);
                }
            }
        }
        return list.Distinct(StringComparer.OrdinalIgnoreCase).Take(60).ToList();
    }

    private static bool IsLikelyChatModel(string id)
    {
        string lower = id.ToLowerInvariant();
        string[] nonChatMarkers = ["-tts", "-image", "imagen", "veo", "embedding", "whisper", "transcribe", "audio", "moderation", "dall-e", "nano-banana"];
        return !nonChatMarkers.Any(lower.Contains);
    }

    private static string BuildSystemPrompt(AiActionType action, bool isVietnamese, AppLanguage uiLang, string targetTranslateLang, string customExtra)
    {
        string uiOutputLang = uiLang == AppLanguage.Vietnamese ? "Vietnamese" : "English";
        string core = action switch
        {
            AiActionType.Translate => BuildTranslatePrompt(isVietnamese, targetTranslateLang),
            AiActionType.Summarize =>
                $"Summarize the user's text concisely in {uiOutputLang} using 2-4 crisp bullet points. Return ONLY the summary.",
            AiActionType.FixGrammar =>
                "Fix spelling, grammar, and punctuation while preserving the original language and tone. Return ONLY the corrected text.",
            AiActionType.RewriteProfessional =>
                "Rewrite the text to be clearer, more polished, and natural in its original language. Return ONLY the rewritten text.",
            AiActionType.Explain =>
                $"Explain the selected text (or code snippet/term) clearly and concisely in {uiOutputLang} in 2-5 sentences so anyone can understand quickly.",
            _ => $"Help process the text concisely in {uiOutputLang}."
        };

        if (!string.IsNullOrWhiteSpace(customExtra))
        {
            core += "\nAdditional user preference: " + customExtra.Trim();
        }
        return core;
    }

    private static string BuildTranslatePrompt(bool isVietnamese, string targetTranslateLang)
    {
        if (string.IsNullOrWhiteSpace(targetTranslateLang) ||
            string.Equals(targetTranslateLang, "auto", StringComparison.OrdinalIgnoreCase))
        {
            return isVietnamese
                ? "Translate the user's Vietnamese text into natural, idiomatic English. Return ONLY the translated text with no extra commentary."
                : "Translate the user's text into natural, clear Vietnamese. Return ONLY the translated text with no extra commentary.";
        }
        var opt = ConfigManager.GetTranslateLanguage(targetTranslateLang);
        return $"Translate the user's text into natural, idiomatic {opt.EnglishPromptName}. Return ONLY the translated text with no extra commentary.";
    }

    private static async Task<string> SendChatCompletionAsync(
        AppConfig config,
        string systemPrompt,
        string userContent,
        CancellationToken ct)
    {
        var payload = new
        {
            model = config.AiModel.Trim(),
            temperature = 0.2,
            messages = new[]
            {
                new { role = "system", content = systemPrompt },
                new { role = "user", content = userContent }
            }
        };

        using var req = new HttpRequestMessage(HttpMethod.Post, config.AiEndpoint.Trim());
        req.Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json");

        if (!string.IsNullOrWhiteSpace(config.AiApiKey))
        {
            req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", config.AiApiKey.Trim());
        }

        if (config.AiProvider == AiProviderKind.OpenRouter)
        {
            req.Headers.TryAddWithoutValidation("HTTP-Referer", "https://github.com/hoangquocviet-dev/snappill");
            req.Headers.TryAddWithoutValidation("X-Title", "SnapPill");
        }

        HttpResponseMessage resp;
        try
        {
            resp = await Http.SendAsync(req, ct);
        }
        catch (HttpRequestException) when (config.AiEndpoint.Contains("localhost", StringComparison.OrdinalIgnoreCase) ||
                                           config.AiEndpoint.Contains("127.0.0.1", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(L.T(
                "Chưa bật Ollama trên máy (localhost:11434).\nHãy mở Ollama, hoặc bấm nút Cài đặt bên dưới để nhập API key cá nhân (Google Gemini / OpenRouter / OpenAI / DeepSeek).",
                "Local Ollama is not running (localhost:11434).\nStart Ollama, or click Settings below to enter your own API key (Google Gemini / OpenRouter / OpenAI / DeepSeek)."));
        }

        using var _ = resp;
        string body = await resp.Content.ReadAsStringAsync(ct);

        if (!resp.IsSuccessStatusCode)
        {
            string snippet = body.Length > 260 ? body[..260] + "..." : body;
            throw new InvalidOperationException($"AI API ({(int)resp.StatusCode}): {snippet}");
        }

        using var doc = JsonDocument.Parse(body);
        if (doc.RootElement.TryGetProperty("choices", out var choices) &&
            choices.GetArrayLength() > 0 &&
            choices[0].TryGetProperty("message", out var msg) &&
            msg.TryGetProperty("content", out var content))
        {
            return (content.GetString() ?? string.Empty).Trim();
        }

        throw new InvalidOperationException("Unexpected AI response format.");
    }
}
