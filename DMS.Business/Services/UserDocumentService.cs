using DMS.Business.Exceptions;
using DMS.Business.Interfaces;
using DMS.DAL;
using DMS.DAL.Entities;
using DMS.DAL.Enums;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace DMS.Business.Services;

public class UserDocumentService : IUserDocumentService
{
    private readonly DmsDbContext _context;
    private readonly ILogger<UserDocumentService> _logger;

    public UserDocumentService(DmsDbContext context, ILogger<UserDocumentService> logger)
    {
        _context = context;
        _logger = logger;
    }

    public async Task<UserDocument?> GetAsync(Guid userId, Guid documentId, CancellationToken ct = default)
    {
        return await _context.UserDocuments
            .FirstOrDefaultAsync(ud => ud.User.EntityId == userId && ud.Document.EntityId == documentId, ct);
    }

    public async Task<IReadOnlyList<UserDocument>> GetByUserAsync(Guid userId, CancellationToken ct = default)
    {
        return await _context.UserDocuments
            .Include(ud => ud.Document)
            .Where(ud => ud.User.EntityId == userId)
            .AsNoTracking()
            .ToListAsync(ct);
    }

    public async Task<IReadOnlyList<UserDocument>> GetByDocumentAsync(Guid documentId, CancellationToken ct = default)
    {
        return await _context.UserDocuments
            .Include(ud => ud.User)
            .Where(ud => ud.Document.EntityId == documentId)
            .AsNoTracking()
            .ToListAsync(ct);
    }

    public async Task<bool> ExistsAsync(Guid userId, Guid documentId, CancellationToken ct = default)
    {
        return await _context.UserDocuments
            .AnyAsync(ud => ud.User.EntityId == userId && ud.Document.EntityId == documentId, ct);
    }

    public async Task<bool> HasPermissionAsync(Guid userId, Guid documentId, Permission permission, CancellationToken ct = default)
    {
        return await _context.UserDocuments
            .AnyAsync(ud => ud.User.EntityId == userId && ud.Document.EntityId == documentId && ud.Permission == permission, ct);
    }

    public async Task<UserDocument> GrantAsync(Guid userId, Guid documentId, Permission permission, CancellationToken ct = default)
    {
        var user = await _context.Users.FirstOrDefaultAsync(u => u.EntityId == userId, ct)
            ?? throw new NotFoundException($"User with ID {userId} not found.");
        var document = await _context.Documents.FirstOrDefaultAsync(d => d.EntityId == documentId, ct)
            ?? throw new NotFoundException($"Document with ID {documentId} not found.");

        if (await _context.UserDocuments.AnyAsync(ud => ud.UserId == user.Id && ud.DocumentId == document.Id, ct))
        {
            throw new ConflictException($"User {userId} already has access to document {documentId}.");
        }

        var userDocument = new UserDocument
        {
            UserId = user.Id,
            User = user,
            DocumentId = document.Id,
            Document = document,
            Permission = permission
        };

        await _context.UserDocuments.AddAsync(userDocument, ct);

        _logger.LogInformation("Granted {Permission} on document {DocumentId} to user {UserId}", permission, documentId, userId);
        return userDocument;
    }

    public async Task<bool> UpdatePermissionAsync(Guid userId, Guid documentId, Permission permission, CancellationToken ct = default)
    {
        var userDocument = await GetAsync(userId, documentId, ct);
        if (userDocument == null)
        {
            return false;
        }

        userDocument.Permission = permission;
        _context.UserDocuments.Update(userDocument);

        _logger.LogInformation("Changed permission on document {DocumentId} for user {UserId} to {Permission}", documentId, userId, permission);
        return true;
    }

    public async Task<bool> RevokeAsync(Guid userId, Guid documentId, CancellationToken ct = default)
    {
        var userDocument = await GetAsync(userId, documentId, ct);
        if (userDocument == null)
        {
            return false;
        }

        _context.UserDocuments.Remove(userDocument);

        _logger.LogInformation("Revoked access on document {DocumentId} for user {UserId}", documentId, userId);
        return true;
    }

    public async Task ChangePermissionAsync(Guid currentUserId, Guid documentId, Guid targetUserId, Permission permission, CancellationToken ct = default)
    {
        await EnsureOwnerAsync(currentUserId, documentId, ct);

        if (currentUserId == targetUserId)
        {
            throw new ArgumentException("You cannot change your own permission.");
        }

        var userDocument = await GetAsync(targetUserId, documentId, ct)
            ?? throw new NotFoundException($"User {targetUserId} has no access to document {documentId}.");

        userDocument.Permission = permission;
        _context.UserDocuments.Update(userDocument);

        _logger.LogInformation("User {CurrentUserId} changed permission on document {DocumentId} for user {TargetUserId} to {Permission}",
            currentUserId, documentId, targetUserId, permission);
    }

    public async Task RemoveUserAsync(Guid currentUserId, Guid documentId, Guid targetUserId, CancellationToken ct = default)
    {
        await EnsureOwnerAsync(currentUserId, documentId, ct);

        if (currentUserId == targetUserId)
        {
            throw new ArgumentException("You cannot remove yourself, leave the document instead.");
        }

        var userDocument = await GetAsync(targetUserId, documentId, ct)
            ?? throw new NotFoundException($"User {targetUserId} has no access to document {documentId}.");

        _context.UserDocuments.Remove(userDocument);

        _logger.LogInformation("User {CurrentUserId} removed user {TargetUserId} from document {DocumentId}", currentUserId, targetUserId, documentId);
    }

    public async Task LeaveAsync(Guid currentUserId, Guid documentId, CancellationToken ct = default)
    {
        var userDocument = await GetAsync(currentUserId, documentId, ct)
            ?? throw new NotFoundException($"Document with ID {documentId} not found.");

        if (userDocument.Permission == Permission.Owner)
        {
            var ownerCount = await _context.UserDocuments
                .CountAsync(ud => ud.DocumentId == userDocument.DocumentId && ud.Permission == Permission.Owner, ct);
            if (ownerCount <= 1)
            {
                throw new ConflictException("The last owner cannot leave the document. Make someone else an owner first or delete the document.");
            }
        }

        _context.UserDocuments.Remove(userDocument);

        _logger.LogInformation("User {CurrentUserId} left document {DocumentId}", currentUserId, documentId);
    }

    private async Task EnsureOwnerAsync(Guid userId, Guid documentId, CancellationToken ct)
    {
        var userDocument = await GetAsync(userId, documentId, ct)
            ?? throw new NotFoundException($"Document with ID {documentId} not found.");

        if (userDocument.Permission != Permission.Owner)
        {
            _logger.LogWarning("User {UserId} tried to manage access to document {DocumentId} without being an owner", userId, documentId);
            throw new ForbiddenException($"User {userId} is not an owner of document {documentId}.");
        }
    }
}
