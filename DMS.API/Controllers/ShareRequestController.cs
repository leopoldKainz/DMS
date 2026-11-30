using DMS.API.Auth;
using DMS.Business.Exceptions;
using DMS.Business.Interfaces;
using DMS.DAL.DTOs;
using DMS.DAL.Entities;
using Mapster;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DMS.API.Controllers;

[ApiController]
[Authorize]
[Route("[controller]")]
public class ShareRequestController : ControllerBase
{
    private readonly IShareRequestService _shareRequestService;
    private readonly IUserService _userService;
    private readonly IUnitOfWork _unitOfWork;

    public ShareRequestController(IShareRequestService shareRequestService, IUserService userService, IUnitOfWork unitOfWork)
    {
        _shareRequestService = shareRequestService;
        _userService = userService;
        _unitOfWork = unitOfWork;
    }

    [HttpPost]
    public async Task<ActionResult<ShareRequestDto>> Create([FromBody] CreateShareRequestDto dto)
    {
        User reciever = await _userService.GetByUsernameAsync(dto.Username)
            ?? throw new NotFoundException($"User '{dto.Username}' not found.");

        ShareRequest shareRequest = await _shareRequestService.CreateAsync(User.GetUserId(), reciever.EntityId, dto.DocumentId);
        await _unitOfWork.SaveChangesAsync();

        return StatusCode(StatusCodes.Status201Created, shareRequest.Adapt<ShareRequestDto>());
    }

    [HttpGet("incoming")]
    public async Task<ActionResult<List<ShareRequestDto>>> GetIncoming()
    {
        IReadOnlyList<ShareRequest> requests = await _shareRequestService.GetByRecieverAsync(User.GetUserId());
        return Ok(requests.OrderByDescending(sr => sr.CreatedAt).Adapt<List<ShareRequestDto>>());
    }

    [HttpGet("outgoing")]
    public async Task<ActionResult<List<ShareRequestDto>>> GetOutgoing()
    {
        IReadOnlyList<ShareRequest> requests = await _shareRequestService.GetByOwnerAsync(User.GetUserId());
        return Ok(requests.OrderByDescending(sr => sr.CreatedAt).Adapt<List<ShareRequestDto>>());
    }

    [HttpPost("{id:guid}/accept")]
    public async Task<ActionResult> Accept(Guid id)
    {
        await _shareRequestService.AcceptAsync(id, User.GetUserId());
        await _unitOfWork.SaveChangesAsync();
        return NoContent();
    }

    [HttpPost("{id:guid}/decline")]
    public async Task<ActionResult> Decline(Guid id)
    {
        await _shareRequestService.DeclineAsync(id, User.GetUserId());
        await _unitOfWork.SaveChangesAsync();
        return NoContent();
    }

    [HttpDelete("{id:guid}")]
    public async Task<ActionResult> Cancel(Guid id)
    {
        await _shareRequestService.CancelAsync(id, User.GetUserId());
        await _unitOfWork.SaveChangesAsync();
        return NoContent();
    }
}
