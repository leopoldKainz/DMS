namespace DMS.DAL.DTOs;

public record DocumentDto(
    Guid Id,
    string Name,
    string Type,
    long Size,
    DateTime CreatedAt
)
{
    public DateTime? UpdatedOn { get; init; }
    public string OcrStatus { get; init; } = string.Empty;
    public string SummaryStatus { get; init; } = string.Empty;
    public string? Summary { get; init; }
    public DocumentMetadataDto Metadata { get; init; } = new(null, null);
}
