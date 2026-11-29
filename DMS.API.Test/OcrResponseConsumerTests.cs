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
public class OcrResponseConsumerTests
{
    private Mock<DmsDbContext> _mockDbContext = null!;
    private Mock<ConsumeContext<OcrDocumentResponse>> _mockConsumeContext = null!;
    private OcrResponseConsumer _consumer = null!;
    private List<Document> _documents = null!;

    [SetUp]
    public void SetUp()
    {
        _documents = new List<Document>();
        var mockDbSet = _documents.BuildMockDbSet();

        _mockDbContext = new Mock<DmsDbContext>(new DbContextOptions<DmsDbContext>());
        _mockDbContext.Setup(c => c.Set<Document>()).Returns(mockDbSet.Object);

        _mockConsumeContext = new Mock<ConsumeContext<OcrDocumentResponse>>();
        _consumer = new OcrResponseConsumer(_mockDbContext.Object, NullLogger<OcrResponseConsumer>.Instance);
    }

    [Test]
    public async Task Consume_StatusProcessing_UpdatesDocumentOcrStatus()
    {
        // Arrange
        var docId = Guid.NewGuid();
        var document = new Document
        {
            Id = 1,
            EntityId = docId,
            Name = "scan.pdf",
            Type = "pdf",
            OcrStatus = OcrStatus.Pending
        };
        _documents.Add(document);

        var message = new OcrDocumentResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = docId,
            Status = OcrStatus.Processing
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.OcrStatus, Is.EqualTo(OcrStatus.Processing));
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    [Test]
    public async Task Consume_StatusDone_UpdatesDocumentOcrStatus()
    {
        // Arrange
        var docId = Guid.NewGuid();
        var document = new Document
        {
            Id = 1,
            EntityId = docId,
            Name = "scan.pdf",
            Type = "pdf",
            OcrStatus = OcrStatus.Processing
        };
        _documents.Add(document);

        var message = new OcrDocumentResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = docId,
            Status = OcrStatus.Done,
            ExtractedText = "Recognized content"
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.OcrStatus, Is.EqualTo(OcrStatus.Done));
        Assert.That(document.SummaryStatus, Is.EqualTo(SummaryStatus.Pending));
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    [Test]
    public async Task Consume_StatusDone_PublishesSummaryRequestWithExtractedText()
    {
        // Arrange
        var docId = Guid.NewGuid();
        var jobId = Guid.NewGuid();
        _documents.Add(new Document
        {
            Id = 1,
            EntityId = docId,
            Name = "scan.pdf",
            Type = "pdf",
            OcrStatus = OcrStatus.Processing
        });

        var message = new OcrDocumentResponse
        {
            JobId = jobId,
            DocumentId = docId,
            Status = OcrStatus.Done,
            ExtractedText = "Recognized content"
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        GenerateDocumentSummary? published = null;
        _mockConsumeContext
            .Setup(c => c.Publish(It.IsAny<GenerateDocumentSummary>(), It.IsAny<CancellationToken>()))
            .Callback<GenerateDocumentSummary, CancellationToken>((m, _) => published = m)
            .Returns(Task.CompletedTask);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(published, Is.Not.Null);
        Assert.Multiple(() =>
        {
            Assert.That(published!.DocumentId, Is.EqualTo(docId));
            Assert.That(published.JobId, Is.EqualTo(jobId));
            Assert.That(published.DocumentName, Is.EqualTo("scan.pdf"));
            Assert.That(published.Text, Is.EqualTo("Recognized content"));
        });
    }

    [Test]
    public async Task Consume_StatusDoneWithoutText_DoesNotRequestSummaryAndMarksSummaryFailed()
    {
        // Arrange
        var docId = Guid.NewGuid();
        var document = new Document
        {
            Id = 1,
            EntityId = docId,
            Name = "empty.pdf",
            Type = "pdf",
            OcrStatus = OcrStatus.Processing
        };
        _documents.Add(document);

        var message = new OcrDocumentResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = docId,
            Status = OcrStatus.Done,
            ExtractedText = "   "
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.SummaryStatus, Is.EqualTo(SummaryStatus.Failed));
        _mockConsumeContext.Verify(
            c => c.Publish(It.IsAny<GenerateDocumentSummary>(), It.IsAny<CancellationToken>()), Times.Never);
    }

    [TestCase(OcrStatus.Processing)]
    [TestCase(OcrStatus.Failed)]
    public async Task Consume_StatusNotDone_DoesNotRequestSummary(OcrStatus status)
    {
        // Arrange
        var docId = Guid.NewGuid();
        _documents.Add(new Document { Id = 1, EntityId = docId, Name = "scan.pdf", Type = "pdf" });

        var message = new OcrDocumentResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = docId,
            Status = status,
            ExtractedText = "some text"
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        _mockConsumeContext.Verify(
            c => c.Publish(It.IsAny<GenerateDocumentSummary>(), It.IsAny<CancellationToken>()), Times.Never);
    }

    [Test]
    public async Task Consume_StatusFailed_UpdatesDocumentOcrStatus()
    {
        // Arrange
        var docId = Guid.NewGuid();
        var document = new Document
        {
            Id = 1,
            EntityId = docId,
            Name = "scan.pdf",
            Type = "pdf",
            OcrStatus = OcrStatus.Processing
        };
        _documents.Add(document);

        var message = new OcrDocumentResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = docId,
            Status = OcrStatus.Failed,
            ErrorMessage = "File corrupted"
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        Assert.That(document.OcrStatus, Is.EqualTo(OcrStatus.Failed));
        Assert.That(document.SummaryStatus, Is.EqualTo(SummaryStatus.Failed));
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
    }

    [Test]
    public async Task Consume_DocumentNotFound_DoesNotThrowAndDoesNotSave()
    {
        // Arrange
        var message = new OcrDocumentResponse
        {
            JobId = Guid.NewGuid(),
            DocumentId = Guid.NewGuid(),
            Status = OcrStatus.Processing
        };
        _mockConsumeContext.Setup(c => c.Message).Returns(message);

        // Act
        await _consumer.Consume(_mockConsumeContext.Object);

        // Assert
        _mockDbContext.Verify(c => c.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Never);
    }
}
