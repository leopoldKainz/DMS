namespace DMS.GenAI.Services;

public interface ISummaryService
{
    Task<string> SummarizeAsync(string text, CancellationToken ct = default);
}
