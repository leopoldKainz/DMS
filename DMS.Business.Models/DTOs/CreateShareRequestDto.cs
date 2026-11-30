namespace DMS.DAL.DTOs;

public record CreateShareRequestDto(
    Guid DocumentId,
    string Username
);
