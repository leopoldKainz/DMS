namespace DMS.DAL.DTOs;

public record ShareRequestDto(
    Guid Id,
    Guid OwnerId,
    string? OwnerUsername,
    Guid RecieverId,
    string? RecieverUsername,
    Guid DocumentId,
    string? DocumentName,
    DateTime CreatedAt
);
