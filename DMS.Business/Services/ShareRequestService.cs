using DMS.Business.Exceptions;
using DMS.Business.Interfaces;
using DMS.DAL;
using DMS.DAL.Entities;
using DMS.DAL.Enums;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace DMS.Business.Services;

public class ShareRequestService : BaseService<ShareRequest>, IShareRequestService
{
    public ShareRequestService(DmsDbContext context, ILogger<ShareRequestService> logger) : base(context, logger)
    {
    }

    public async Task<IReadOnlyList<ShareRequest>> GetByOwnerAsync(Guid ownerId, CancellationToken ct = default)
    {
        return await WithRelations()
            .Where(sr => sr.Owner.EntityId == ownerId)
            .AsNoTracking()
            .ToListAsync(ct);
    }

    public async Task<IReadOnlyList<ShareRequest>> GetByRecieverAsync(Guid recieverId, CancellationToken ct = default)
    {
        return await WithRelations()
            .Where(sr => sr.Reciever.EntityId == recieverId)
            .AsNoTracking()
            .ToListAsync(ct);
    }

    public async Task<IReadOnlyList<ShareRequest>> GetByDocumentAsync(Guid documentId, CancellationToken ct = default)
    {
        return await WithRelations()
            .Where(sr => sr.Document.EntityId == documentId)
            .AsNoTracking()
            .ToListAsync(ct);
    }

    public async Task<ShareRequest?> GetWithRelationsAsync(Guid shareRequestId, CancellationToken ct = default)
    {
        return await WithRelations().FirstOrDefaultAsync(sr => sr.EntityId == shareRequestId, ct);
    }

    public async Task<ShareRequest> CreateAsync(Guid ownerId, Guid recieverId, Guid documentId, CancellationToken ct = default)
    {
        if (ownerId == recieverId)
        {
            throw new ArgumentException("A document cannot be shared with its owner.");
        }

        var owner = await _context.Users.FirstOrDefaultAsync(u => u.EntityId == ownerId, ct)
            ?? throw new NotFoundException($"User with ID {ownerId} not found.");
        var reciever = await _context.Users.FirstOrDefaultAsync(u => u.EntityId == recieverId, ct)
            ?? throw new NotFoundException($"User with ID {recieverId} not found.");
        var document = await _context.Documents.FirstOrDefaultAsync(d => d.EntityId == documentId, ct)
            ?? throw new NotFoundException($"Document with ID {documentId} not found.");

        var isOwner = await _context.UserDocuments
            .AnyAsync(ud => ud.UserId == owner.Id && ud.DocumentId == document.Id && ud.Permission == Permission.Owner, ct);
        if (!isOwner)
        {
            _logger.LogWarning("User {UserId} tried to share document {DocumentId} without being its owner", ownerId, documentId);
            throw new ForbiddenException($"User {ownerId} is not the owner of document {documentId}.");
        }

        if (await _context.UserDocuments.AnyAsync(ud => ud.UserId == reciever.Id && ud.DocumentId == document.Id, ct))
        {
            throw new ConflictException($"User {recieverId} already has access to document {documentId}.");
        }

        if (await ExistsAsync(ownerId, recieverId, documentId, ct))
        {
            throw new ConflictException("This share request already exists.");
        }

        var shareRequest = new ShareRequest
        {
            Owner = owner,
            Reciever = reciever,
            Document = document
        };

        await _dbSet.AddAsync(shareRequest, ct);

        _logger.LogInformation("Share request {ShareRequestId} created: document {DocumentId} from {OwnerId} to {RecieverId}",
            shareRequest.EntityId, documentId, ownerId, recieverId);
        return shareRequest;
    }

    public async Task<bool> ExistsAsync(Guid ownerId, Guid recieverId, Guid documentId, CancellationToken ct = default)
    {
        return await _dbSet.AnyAsync(sr =>
            sr.Owner.EntityId == ownerId &&
            sr.Reciever.EntityId == recieverId &&
            sr.Document.EntityId == documentId, ct);
    }

    public async Task AcceptAsync(Guid shareRequestId, Guid recieverId, CancellationToken ct = default)
    {
        var shareRequest = await GetForRecieverAsync(shareRequestId, recieverId, ct);
        var reciever = shareRequest.Reciever;
        var document = shareRequest.Document;

        var hasAccess = await _context.UserDocuments
            .AnyAsync(ud => ud.UserId == reciever.Id && ud.DocumentId == document.Id, ct);
        if (!hasAccess)
        {
            await _context.UserDocuments.AddAsync(new UserDocument
            {
                UserId = reciever.Id,
                User = reciever,
                DocumentId = document.Id,
                Document = document,
                Permission = Permission.User
            }, ct);
        }

        _dbSet.Remove(shareRequest);

        _logger.LogInformation("Share request {ShareRequestId} accepted: user {UserId} got {Permission} on document {DocumentId}",
            shareRequestId, reciever.EntityId, Permission.User, document.EntityId);
    }

    public async Task DeclineAsync(Guid shareRequestId, Guid recieverId, CancellationToken ct = default)
    {
        var shareRequest = await GetForRecieverAsync(shareRequestId, recieverId, ct);
        _dbSet.Remove(shareRequest);

        _logger.LogInformation("Share request {ShareRequestId} declined by user {UserId}", shareRequestId, recieverId);
    }

    public async Task CancelAsync(Guid shareRequestId, Guid ownerId, CancellationToken ct = default)
    {
        var shareRequest = await GetWithRelationsAsync(shareRequestId, ct)
            ?? throw new NotFoundException($"Share request {shareRequestId} not found.");

        if (shareRequest.Owner.EntityId != ownerId)
        {
            _logger.LogWarning("User {UserId} tried to cancel share request {ShareRequestId} without being its sender", ownerId, shareRequestId);
            throw new ForbiddenException($"User {ownerId} did not send share request {shareRequestId}.");
        }

        _dbSet.Remove(shareRequest);

        _logger.LogInformation("Share request {ShareRequestId} cancelled by user {UserId}", shareRequestId, ownerId);
    }

    private async Task<ShareRequest> GetForRecieverAsync(Guid shareRequestId, Guid recieverId, CancellationToken ct)
    {
        var shareRequest = await GetWithRelationsAsync(shareRequestId, ct)
            ?? throw new NotFoundException($"Share request {shareRequestId} not found.");

        if (shareRequest.Reciever.EntityId != recieverId)
        {
            _logger.LogWarning("User {UserId} tried to answer share request {ShareRequestId} addressed to someone else", recieverId, shareRequestId);
            throw new ForbiddenException($"Share request {shareRequestId} is not addressed to user {recieverId}.");
        }

        return shareRequest;
    }

    private IQueryable<ShareRequest> WithRelations()
    {
        return _dbSet
            .Include(sr => sr.Owner)
            .Include(sr => sr.Reciever)
            .Include(sr => sr.Document);
    }
}
