namespace DMS.Business.Models;

public record GenerateDocumentSummary
{
    public Guid JobId { get; init; }
    public Guid DocumentId { get; init; }
    public string? DocumentName { get; init; }
    public string Text { get; init; } = string.Empty;
}
