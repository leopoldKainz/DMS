using System.Net;
using System.Text;
using System.Text.Json;
using DMS.GenAI.Options;
using DMS.GenAI.Services;
using Microsoft.Extensions.Logging.Abstractions;

namespace DMS.GenAI.Test;

[TestFixture]
public class GeminiSummaryServiceTests
{
    private const string SuccessBody = """
        {
          "candidates": [
            {
              "content": { "role": "model", "parts": [ { "text": "  Kurze Zusammenfassung.  " } ] },
              "finishReason": "STOP"
            }
          ]
        }
        """;

    private FakeHandler _handler = null!;
    private GeminiOptions _options = null!;

    [SetUp]
    public void SetUp()
    {
        _handler = new FakeHandler();
        _options = new GeminiOptions
        {
            ApiKey = "test-key",
            Model = "test-model",
            MaxAttempts = 3,
            RetryDelaySeconds = 0
        };
    }

    [TearDown]
    public void TearDown() => _handler.Dispose();

    private GeminiSummaryService CreateService()
    {
        var client = new HttpClient(_handler) { BaseAddress = new Uri(_options.BaseUrl) };
        return new GeminiSummaryService(client, Microsoft.Extensions.Options.Options.Create(_options),
            NullLogger<GeminiSummaryService>.Instance);
    }

    [Test]
    public async Task SummarizeAsync_Success_ReturnsTrimmedSummaryAndSendsCorrectRequest()
    {
        // Arrange
        _handler.Responses.Enqueue(Json(HttpStatusCode.OK, SuccessBody));
        var service = CreateService();

        // Act
        var summary = await service.SummarizeAsync("Dies ist ein Vertrag.");

        // Assert
        Assert.That(summary, Is.EqualTo("Kurze Zusammenfassung."));
        Assert.That(_handler.Requests, Has.Count.EqualTo(1));

        var request = _handler.Requests[0];
        Assert.Multiple(() =>
        {
            Assert.That(request.Method, Is.EqualTo(HttpMethod.Post));
            Assert.That(request.Uri.AbsoluteUri,
                Is.EqualTo("https://generativelanguage.googleapis.com/v1beta/models/test-model:generateContent"));
            Assert.That(request.ApiKey, Is.EqualTo("test-key"));
        });

        using var json = JsonDocument.Parse(request.Body);
        var root = json.RootElement;
        Assert.Multiple(() =>
        {
            Assert.That(root.GetProperty("contents")[0].GetProperty("parts")[0].GetProperty("text").GetString(),
                Is.EqualTo("Dies ist ein Vertrag."));
            Assert.That(root.GetProperty("systemInstruction").GetProperty("parts")[0].GetProperty("text").GetString(),
                Does.Contain("same language"));
        });
    }

    [Test]
    public async Task SummarizeAsync_TextTooLong_TruncatesInput()
    {
        // Arrange
        _options.MaxInputChars = 10;
        _handler.Responses.Enqueue(Json(HttpStatusCode.OK, SuccessBody));
        var service = CreateService();

        // Act
        await service.SummarizeAsync(new string('a', 50));

        // Assert
        using var json = JsonDocument.Parse(_handler.Requests[0].Body);
        var sentText = json.RootElement.GetProperty("contents")[0].GetProperty("parts")[0].GetProperty("text").GetString();
        Assert.That(sentText, Has.Length.EqualTo(10));
    }

    [Test]
    public async Task SummarizeAsync_TransientError_RetriesAndSucceeds()
    {
        // Arrange
        _handler.Responses.Enqueue(Json(HttpStatusCode.TooManyRequests, """{ "error": "rate limit" }"""));
        _handler.Responses.Enqueue(Json(HttpStatusCode.ServiceUnavailable, """{ "error": "overloaded" }"""));
        _handler.Responses.Enqueue(Json(HttpStatusCode.OK, SuccessBody));
        var service = CreateService();

        // Act
        var summary = await service.SummarizeAsync("Text");

        // Assert
        Assert.That(summary, Is.EqualTo("Kurze Zusammenfassung."));
        Assert.That(_handler.Requests, Has.Count.EqualTo(3));
    }

    [Test]
    public void SummarizeAsync_TransientErrorOnEveryAttempt_ThrowsAfterMaxAttempts()
    {
        // Arrange
        for (var i = 0; i < 3; i++)
        {
            _handler.Responses.Enqueue(Json(HttpStatusCode.TooManyRequests, """{ "error": "rate limit" }"""));
        }
        var service = CreateService();

        // Act & Assert
        var ex = Assert.ThrowsAsync<SummaryGenerationException>(() => service.SummarizeAsync("Text"));
        Assert.That(ex!.Message, Does.Contain("429"));
        Assert.That(_handler.Requests, Has.Count.EqualTo(3));
    }

    [Test]
    public async Task SummarizeAsync_NetworkError_RetriesAndSucceeds()
    {
        // Arrange
        _handler.Exceptions.Enqueue(new HttpRequestException("Connection reset"));
        _handler.Responses.Enqueue(Json(HttpStatusCode.OK, SuccessBody));
        var service = CreateService();

        // Act
        var summary = await service.SummarizeAsync("Text");

        // Assert
        Assert.That(summary, Is.EqualTo("Kurze Zusammenfassung."));
        Assert.That(_handler.Requests, Has.Count.EqualTo(2));
    }

    [Test]
    public void SummarizeAsync_TimeoutOnEveryAttempt_ThrowsAfterMaxAttempts()
    {
        // Arrange
        _options.TimeoutSeconds = 1;
        _options.MaxAttempts = 2;
        _handler.HangForever = true;
        var service = CreateService();

        // Act & Assert
        var ex = Assert.ThrowsAsync<SummaryGenerationException>(() => service.SummarizeAsync("Text"));
        Assert.That(ex!.Message, Does.Contain("no response within 1 seconds"));
        Assert.That(_handler.Requests, Has.Count.EqualTo(2));
    }

    [Test]
    public void SummarizeAsync_CallerCancels_ThrowsOperationCanceledWithoutRetry()
    {
        // Arrange
        _handler.HangForever = true;
        var service = CreateService();
        using var cts = new CancellationTokenSource(TimeSpan.FromMilliseconds(200));

        // Act & Assert
        Assert.CatchAsync<OperationCanceledException>(() => service.SummarizeAsync("Text", cts.Token));
        Assert.That(_handler.Requests, Has.Count.EqualTo(1));
    }

    [Test]
    public void SummarizeAsync_ClientError_ThrowsWithoutRetry()
    {
        // Arrange
        _handler.Responses.Enqueue(Json(HttpStatusCode.BadRequest, """{ "error": "invalid model" }"""));
        var service = CreateService();

        // Act & Assert
        var ex = Assert.ThrowsAsync<SummaryGenerationException>(() => service.SummarizeAsync("Text"));
        Assert.That(ex!.Message, Does.Contain("400").And.Contain("invalid model"));
        Assert.That(_handler.Requests, Has.Count.EqualTo(1));
    }

    [Test]
    public void SummarizeAsync_NoCandidateText_ThrowsWithFinishReason()
    {
        // Arrange
        _handler.Responses.Enqueue(Json(HttpStatusCode.OK, """{ "candidates": [ { "finishReason": "SAFETY" } ] }"""));
        var service = CreateService();

        // Act & Assert
        var ex = Assert.ThrowsAsync<SummaryGenerationException>(() => service.SummarizeAsync("Text"));
        Assert.That(ex!.Message, Does.Contain("SAFETY"));
    }

    [Test]
    public void SummarizeAsync_MissingApiKey_ThrowsWithoutRequest()
    {
        // Arrange
        _options.ApiKey = "";
        var service = CreateService();

        // Act & Assert
        Assert.ThrowsAsync<SummaryGenerationException>(() => service.SummarizeAsync("Text"));
        Assert.That(_handler.Requests, Is.Empty);
    }

    [Test]
    public void SummarizeAsync_EmptyText_ThrowsArgumentException()
    {
        var service = CreateService();

        Assert.ThrowsAsync<ArgumentException>(() => service.SummarizeAsync("   "));
        Assert.That(_handler.Requests, Is.Empty);
    }

    private static HttpResponseMessage Json(HttpStatusCode status, string body) =>
        new(status) { Content = new StringContent(body, Encoding.UTF8, "application/json") };

    private sealed record CapturedRequest(HttpMethod Method, Uri Uri, string? ApiKey, string Body);

    private sealed class FakeHandler : HttpMessageHandler
    {
        public Queue<HttpResponseMessage> Responses { get; } = new();
        public Queue<Exception> Exceptions { get; } = new();
        public List<CapturedRequest> Requests { get; } = new();
        public bool HangForever { get; set; }

        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            var body = request.Content == null ? "" : await request.Content.ReadAsStringAsync(cancellationToken);
            var apiKey = request.Headers.TryGetValues("x-goog-api-key", out var values) ? values.Single() : null;
            Requests.Add(new CapturedRequest(request.Method, request.RequestUri!, apiKey, body));

            if (HangForever)
            {
                await Task.Delay(Timeout.Infinite, cancellationToken);
            }

            if (Exceptions.Count > 0)
            {
                throw Exceptions.Dequeue();
            }

            return Responses.Count > 0
                ? Responses.Dequeue()
                : throw new InvalidOperationException("No fake response configured.");
        }
    }
}
