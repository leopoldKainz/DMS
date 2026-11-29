namespace DMS.GenAI.Options;

public class GeminiOptions
{
    public const string SectionName = "Gemini";

    public string ApiKey { get; set; } = string.Empty;
    public string Model { get; set; } = "gemini-3.8-flash";
    public string BaseUrl { get; set; } = "https://generativelanguage.googleapis.com/v1beta/";

    /// <summary>Longer texts are truncated before being sent to the model.</summary>
    public int MaxInputChars { get; set; } = 200_000;

    /// <summary>Attempts per request for transient errors (HTTP 429 / 5xx, timeouts, network errors).</summary>
    public int MaxAttempts { get; set; } = 3;
    public int RetryDelaySeconds { get; set; } = 5;

    /// <summary>Timeout per attempt.</summary>
    public int TimeoutSeconds { get; set; } = 60;
}
