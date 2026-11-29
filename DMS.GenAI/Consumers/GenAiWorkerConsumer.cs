using DMS.Business.Models;
using DMS.DAL.Enums;
using DMS.GenAI.Services;
using MassTransit;
using Microsoft.Extensions.Logging;

namespace DMS.GenAI.Consumers;

public class GenAiWorkerConsumer : IConsumer<GenerateDocumentSummary>
{
    private readonly ISummaryService _summaryService;
    private readonly ILogger<GenAiWorkerConsumer> _logger;

    public GenAiWorkerConsumer(ISummaryService summaryService, ILogger<GenAiWorkerConsumer> logger)
    {
        _summaryService = summaryService;
        _logger = logger;
    }

    public async Task Consume(ConsumeContext<GenerateDocumentSummary> context)
    {
        var message = context.Message;
        _logger.LogInformation("Received summary request for Job {JobId}, Document {DocumentId} ({Length} characters)",
            message.JobId, message.DocumentId, message.Text.Length);

        // 1. Notify that we have started working on the document
        await context.Publish(new DocumentSummaryResponse
        {
            JobId = message.JobId,
            DocumentId = message.DocumentId,
            Status = SummaryStatus.Processing,
            Timestamp = DateTime.UtcNow
        });

        try
        {
            // 2. Generate the summary with Gemini
            var summary = await _summaryService.SummarizeAsync(message.Text, context.CancellationToken);
            _logger.LogInformation("Generated summary with {Length} characters for document {DocumentId}",
                summary.Length, message.DocumentId);

            // 3. Send the result back through the response queue
            await context.Publish(new DocumentSummaryResponse
            {
                JobId = message.JobId,
                DocumentId = message.DocumentId,
                Status = SummaryStatus.Done,
                Summary = summary,
                Timestamp = DateTime.UtcNow
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed summary generation for Job {JobId}, Document {DocumentId}",
                message.JobId, message.DocumentId);

            // Notify error through the response queue
            await context.Publish(new DocumentSummaryResponse
            {
                JobId = message.JobId,
                DocumentId = message.DocumentId,
                Status = SummaryStatus.Failed,
                ErrorMessage = ex.Message,
                Timestamp = DateTime.UtcNow
            });

            throw;
        }
    }
}
