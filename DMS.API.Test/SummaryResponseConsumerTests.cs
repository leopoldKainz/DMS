using DMS.API.Consumers;
using DMS.Business.Models;
using DMS.DAL;
using DMS.DAL.Entities;
using DMS.DAL.Enums;
using MassTransit;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using MockQueryable.Moq;
using Moq;

namespace DMS.API.Test;

[TestFixture]
public class SummaryResponseConsumerTests
{
    private Mock<DmsDbContext> _mockDbContext = null!;
    private Mock<ConsumeContext<DocumentSummaryResponse>> _mockConsumeContext = null!;
    private SummaryResponseConsumer _consumer = null!;
    private List<Document> _documents = null!;

    [SetUp]
    public void SetUp()
    {
        _documents = new List<Document>();
        var mockDbSet = _documents.BuildMockDbSet();

        _mockDbContext = new Mock<DmsDbContext>(new DbContextOptions<DmsDbContext>());
        _mockDbContext.Setup(c => c.Set<Document>()).Returns(mockDbSet.Object);

        _mockConsumeContext = new Mock<ConsumeContext<DocumentSummaryResponse>>();
        _consumer = new SummaryResponseConsumer(_mockDbContext.Object, NullLogger<SummaryResponseConsumer>.Instance);
    }

    private Document AddDocument(SummaryStatus status, string? summary = null)
    {
        var document = new Document
        {
            Id = 1,
            EntityId = Guid.NewGuid(),
            Name = "contract.pdf",
            Type = "pdf",
            OcrStatus = OcrStatus.Done,
            SummaryStatus = status,
            Summary = summary
        };
        _documents.Add(document);
        return document;
    }

    private void SetupMessage(Guid documentId, SummaryStatus status, string? summary = null)
    {
        _mockConsumeContext.Setup(c => c.Message).Returns(new DocumentSummaryResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = documentId,
            Status = status,
            Summary = summary
        });
    }

    [Test]
    public async Task Consume_StatusProcessing_UpdatesSummaryStatus()
    {
        // Arrange
        var document = AddDocument(SummaryStatus.Pending);
        SetupMessage(document.EntityId, SummaryStatus.Processing);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.SummaryStatus, Is.EqualTo(SummaryStatus.Processing));
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    [Test]
    public async Task Consume_StatusDone_StoresSummary()
    {
        // Arrange
        var document = AddDocument(SummaryStatus.Processing);
        SetupMessage(document.EntityId, SummaryStatus.Done, "Ein Mietvertrag zwischen A und B.");

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.Multiple(() =>
        {
            Assert.That(document.SummaryStatus, Is.EqualTo(SummaryStatus.Done));
            Assert.That(document.Summary, Is.EqualTo("Ein Mietvertrag zwischen A und B."));
        });
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    [Test]
    public async Task Consume_StatusFailed_UpdatesStatusWithoutTouchingSummary()
    {
        // Arrange
        var document = AddDocument(SummaryStatus.Processing);
        SetupMessage(document.EntityId, SummaryStatus.Failed);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.SummaryStatus, Is.EqualTo(SummaryStatus.Failed));
        Assert.That(document.Summary, Is.Null);
    }

    [TestCase(SummaryStatus.Done)]
    [TestCase(SummaryStatus.Failed)]
    public async Task Consume_LateProcessingAfterFinalState_IsIgnored(SummaryStatus finalStatus)
    {
        // Arrange
        var document = AddDocument(finalStatus, finalStatus == SummaryStatus.Done ? "Summary" : null);
        SetupMessage(document.EntityId, SummaryStatus.Processing);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.SummaryStatus, Is.EqualTo(finalStatus));
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Never);
    }

    [Test]
    public async Task Consume_DocumentNotFound_DoesNotThrowAndDoesNotSave()
    {
        // Arrange
        SetupMessage(Guid.NewGuid(), SummaryStatus.Done, "Summary");

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Never);
    }
}
