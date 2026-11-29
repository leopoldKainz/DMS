using DMS.DAL.Enums;

namespace DMS.Business.Models;

public record DocumentSummaryResponse
{
    public Guid JobId { get; init; }
    public Guid DocumentId { get; init; }
    public SummaryStatus Status { get; init; }
    public string? Summary { get; init; }
    public string? ErrorMessage { get; init; }
    public DateTime Timestamp { get; init; } = DateTime.UtcNow;
}
