using DMS.Business.Models;
using DMS.DAL.Enums;
using DMS.GenAI.Consumers;
using DMS.GenAI.Services;
using MassTransit;
using Microsoft.Extensions.Logging.Abstractions;
using Moq;

namespace DMS.GenAI.Test;

[TestFixture]
public class GenAiWorkerConsumerTests
{
    private Mock<ISummaryService> _summaryServiceMock = null!;
    private Mock<ConsumeContext<GenerateDocumentSummary>> _consumeContextMock = null!;
    private List<DocumentSummaryResponse> _published = null!;
    private GenAiWorkerConsumer _consumer = null!;

    [SetUp]
    public void SetUp()
    {
        _summaryServiceMock = new Mock<ISummaryService>();
        _consumeContextMock = new Mock<ConsumeContext<GenerateDocumentSummary>>();
        _consumeContextMock.Setup(x => x.CancellationToken).Returns(CancellationToken.None);

        _published = new List<DocumentSummaryResponse>();
        _consumeContextMock
            .Setup(x => x.Publish(It.IsAny<DocumentSummaryResponse>(), It.IsAny<CancellationToken>()))
            .Callback<DocumentSummaryResponse, CancellationToken>((resp, _) => _published.Add(resp))
            .Returns(Task.CompletedTask);

        _consumer = new GenAiWorkerConsumer(_summaryServiceMock.Object, NullLogger<GenAiWorkerConsumer>.Instance);
    }

    private GenerateDocumentSummary SetupMessage(string text = "Rechnung Nr. 42 über 100 Euro.")
    {
        var message = new GenerateDocumentSummary
        {
            JobId = Guid.NewGuid(),
            DocumentId = Guid.NewGuid(),
            DocumentName = "invoice.pdf",
            Text = text
        };
        _consumeContextMock.Setup(x => x.Message).Returns(message);
        return message;
    }

    [Test]
    public async Task Consume_Success_PublishesProcessingAndDoneWithSummary()
    {
        // Arrange
        var message = SetupMessage();
        _summaryServiceMock
            .Setup(x => x.SummarizeAsync(message.Text, It.IsAny<CancellationToken>()))
            .ReturnsAsync("Eine Rechnung über 100 Euro.");

        // Act
        await _consumer.Consume(_consumeContextMock.Object);

        // Assert
        Assert.That(_published, Has.Count.EqualTo(2));
        Assert.Multiple(() =>
        {
            Assert.That(_published[0].Status, Is.EqualTo(SummaryStatus.Processing));
            Assert.That(_published[1].Status, Is.EqualTo(SummaryStatus.Done));
            Assert.That(_published[1].Summary, Is.EqualTo("Eine Rechnung über 100 Euro."));
            Assert.That(_published[1].DocumentId, Is.EqualTo(message.DocumentId));
            Assert.That(_published[1].JobId, Is.EqualTo(message.JobId));
        });
    }

    [Test]
    public void Consume_SummaryServiceThrows_PublishesFailedAndRethrows()
    {
        // Arrange
        var message = SetupMessage();
        _summaryServiceMock
            .Setup(x => x.SummarizeAsync(It.IsAny<string>(), It.IsAny<CancellationToken>()))
            .ThrowsAsync(new SummaryGenerationException("Gemini unavailable"));

        // Act & Assert
        Assert.ThrowsAsync<SummaryGenerationException>(() => _consumer.Consume(_consumeContextMock.Object));

        Assert.That(_published, Has.Count.EqualTo(2));
        Assert.Multiple(() =>
        {
            Assert.That(_published[0].Status, Is.EqualTo(SummaryStatus.Processing));
            Assert.That(_published[1].Status, Is.EqualTo(SummaryStatus.Failed));
            Assert.That(_published[1].ErrorMessage, Is.EqualTo("Gemini unavailable"));
            Assert.That(_published[1].DocumentId, Is.EqualTo(message.DocumentId));
            Assert.That(_published[1].Summary, Is.Null);
        });
    }
}
