using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.Json.Serialization;
using DMS.GenAI.Options;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace DMS.GenAI.Services;

/// <summary>
/// Creates document summaries with the Google Gemini REST API (generateContent).
/// </summary>
public class GeminiSummaryService : ISummaryService
{
    internal const string SystemPrompt =
        "You summarize documents for a document management system. " +
        "Write a concise summary of 3 to 5 sentences covering the purpose and the key facts of the document " +
        "(e.g. parties, dates, amounts, deadlines). " +
        "Always write the summary in the same language as the document text. " +
        "Reply with the summary only, without any introduction, heading or formatting.";

    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web)
    {
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    private readonly HttpClient _httpClient;
    private readonly GeminiOptions _options;
    private readonly ILogger<GeminiSummaryService> _logger;

    public GeminiSummaryService(HttpClient httpClient, IOptions<GeminiOptions> options, ILogger<GeminiSummaryService> logger)
    {
        _httpClient = httpClient;
        _options = options.Value;
        _logger = logger;
    }

    public async Task<string> SummarizeAsync(string text, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(text))
        {
            throw new ArgumentException("Text to summarize must not be empty.", nameof(text));
        }

        if (string.IsNullOrWhiteSpace(_options.ApiKey))
        {
            throw new SummaryGenerationException("Gemini API key is not configured (Gemini__ApiKey).");
        }

        if (text.Length > _options.MaxInputChars)
        {
            _logger.LogInformation("Truncating input from {Length} to {Max} characters", text.Length, _options.MaxInputChars);
            text = text[.._options.MaxInputChars];
        }

        var body = new GenerateContentRequest(
            SystemInstruction: new Content([new Part(SystemPrompt)]),
            Contents: [new Content([new Part(text)], Role: "user")],
            GenerationConfig: new GenerationConfig(Temperature: 0.2));

        var attempts = Math.Max(1, _options.MaxAttempts);
        for (var attempt = 1; ; attempt++)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, $"models/{_options.Model}:generateContent");
            request.Content = JsonContent.Create(body, options: JsonOptions);
            request.Headers.Add("x-goog-api-key", _options.ApiKey);

            // Each attempt gets its own timeout, so a hanging request can be retried.
            using var attemptCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
            attemptCts.CancelAfter(TimeSpan.FromSeconds(_options.TimeoutSeconds));

            HttpResponseMessage response;
            try
            {
                response = await _httpClient.SendAsync(request, attemptCts.Token);
            }
            catch (Exception ex) when (!ct.IsCancellationRequested && ex is OperationCanceledException or HttpRequestException)
            {
                var reason = ex is OperationCanceledException
                    ? $"no response within {_options.TimeoutSeconds} seconds"
                    : $"network error: {ex.Message}";

                if (attempt < attempts)
                {
                    var delay = TimeSpan.FromSeconds(_options.RetryDelaySeconds * attempt);
                    _logger.LogWarning("Gemini request failed ({Reason}) (attempt {Attempt}/{Attempts}), retrying in {Delay}",
                        reason, attempt, attempts, delay);
                    await Task.Delay(delay, ct);
                    continue;
                }

                throw new SummaryGenerationException($"Gemini request failed after {attempts} attempts: {reason}.", ex);
            }

            using var _ = response;

            if (response.IsSuccessStatusCode)
            {
                var result = await response.Content.ReadFromJsonAsync<GenerateContentResponse>(JsonOptions, attemptCts.Token);
                var candidate = result?.Candidates?.FirstOrDefault();
                var summary = string.Concat(candidate?.Content?.Parts?.Select(p => p.Text) ?? []).Trim();

                if (string.IsNullOrEmpty(summary))
                {
                    var reason = candidate?.FinishReason ?? result?.PromptFeedback?.BlockReason ?? "unknown";
                    throw new SummaryGenerationException($"Gemini returned no summary (reason: {reason}).");
                }

                return summary;
            }

            var error = await response.Content.ReadAsStringAsync(ct);
            if (IsTransient(response.StatusCode) && attempt < attempts)
            {
                var delay = TimeSpan.FromSeconds(_options.RetryDelaySeconds * attempt);
                _logger.LogWarning("Gemini request failed with {StatusCode} (attempt {Attempt}/{Attempts}), retrying in {Delay}",
                    (int)response.StatusCode, attempt, attempts, delay);
                await Task.Delay(delay, ct);
                continue;
            }

            throw new SummaryGenerationException(
                $"Gemini request failed with status {(int)response.StatusCode}: {Truncate(error, 500)}");
        }
    }

    private static bool IsTransient(HttpStatusCode status) =>
        status == HttpStatusCode.TooManyRequests || (int)status >= 500;

    private static string Truncate(string value, int max) => value.Length <= max ? value : value[..max] + "...";

    private sealed record GenerateContentRequest(Content SystemInstruction, Content[] Contents, GenerationConfig GenerationConfig);

    private sealed record Content(Part[]? Parts, string? Role = null);

    private sealed record Part(string? Text);

    private sealed record GenerationConfig(double Temperature);

    private sealed record GenerateContentResponse(Candidate[]? Candidates, PromptFeedback? PromptFeedback);

    private sealed record Candidate(Content? Content, string? FinishReason);

    private sealed record PromptFeedback(string? BlockReason);
}
