namespace DMS.GenAI.Services;

public class SummaryGenerationException : Exception
{
    public SummaryGenerationException(string message) : base(message)
    {
    }

    public SummaryGenerationException(string message, Exception innerException) : base(message, innerException)
    {
    }
}
