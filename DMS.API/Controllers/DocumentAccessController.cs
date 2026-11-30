using DMS.API.Auth;
using DMS.Business.Interfaces;
using DMS.DAL.DTOs;
using DMS.DAL.Enums;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DMS.API.Controllers;

[ApiController]
[Authorize]
[Route("Document/{documentId:guid}")]
public class DocumentAccessController : ControllerBase
{
    private readonly IUserDocumentService _userDocumentService;
    private readonly IUnitOfWork _unitOfWork;

    public DocumentAccessController(IUserDocumentService userDocumentService, IUnitOfWork unitOfWork)
    {
        _userDocumentService = userDocumentService;
        _unitOfWork = unitOfWork;
    }

    [HttpPut("users/{userId:guid}")]
    public async Task<ActionResult> ChangePermission(Guid documentId, Guid userId, [FromBody] UpdatePermissionDto dto)
    {
        var permission = Enum.Parse<Permission>(dto.Permission, ignoreCase: true);
        await _userDocumentService.ChangePermissionAsync(User.GetUserId(), documentId, userId, permission);
        await _unitOfWork.SaveChangesAsync();
        return NoContent();
    }

    [HttpDelete("users/{userId:guid}")]
    public async Task<ActionResult> RemoveUser(Guid documentId, Guid userId)
    {
        await _userDocumentService.RemoveUserAsync(User.GetUserId(), documentId, userId);
        await _unitOfWork.SaveChangesAsync();
        return NoContent();
    }

    [HttpPost("leave")]
    public async Task<ActionResult> Leave(Guid documentId)
    {
        await _userDocumentService.LeaveAsync(User.GetUserId(), documentId);
        await _unitOfWork.SaveChangesAsync();
        return NoContent();
    }
}
