using DMS.Business.Models;
using DMS.DAL;
using DMS.DAL.Enums;
using MassTransit;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace DMS.API.Consumers;

public class SummaryResponseConsumer : IConsumer<DocumentSummaryResponse>
{
    private readonly DmsDbContext _dbContext;
    private readonly ILogger<SummaryResponseConsumer> _logger;

    public SummaryResponseConsumer(DmsDbContext dbContext, ILogger<SummaryResponseConsumer> logger)
    {
        _dbContext = dbContext;
        _logger = logger;
    }

    public async Task Consume(ConsumeContext<DocumentSummaryResponse> context)
    {
        var message = context.Message;
        _logger.LogInformation("Received summary response for document {DocumentId}: Status = {Status}", message.DocumentId, message.Status);

        var document = await _dbContext.Documents.FirstOrDefaultAsync(d => d.EntityId == message.DocumentId);
        if (document == null)
        {
            _logger.LogWarning("Document {DocumentId} not found when updating summary status to {Status}", message.DocumentId, message.Status);
            return;
        }

        // Messages may arrive out of order; a late "Processing" must not overwrite a final state.
        if (message.Status == SummaryStatus.Processing && document.SummaryStatus is SummaryStatus.Done or SummaryStatus.Failed)
        {
            _logger.LogInformation("Ignoring late Processing status for document {DocumentId}", message.DocumentId);
            return;
        }

        document.SummaryStatus = message.Status;
        if (message.Status == SummaryStatus.Done)
        {
            document.Summary = message.Summary;
        }

        await _dbContext.SaveChangesAsync();
        _logger.LogInformation("Successfully updated document {DocumentId} summary status to {Status}", message.DocumentId, message.Status);
    }
}
