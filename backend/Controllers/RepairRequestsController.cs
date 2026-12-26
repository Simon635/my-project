using System.Security.Claims;
using backend.Dtos;
using backend.Models;
using backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace backend.Controllers;

[ApiController]
[Route("api/repair-requests")]
public class RepairRequestsController(IRepairRequestService service) : ControllerBase
{
    [Authorize(Roles = "Teacher,Dispatcher")]
    [HttpPost]
    public async Task<ActionResult<RepairRequestResponse>> Create(CreateRepairRequestRequest request)
    {
        var currentUserId = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        var result = await service.CreateAsync(request, currentUserId);

        if (result.Error == "ClassroomNotFound")
            return BadRequest(new ProblemDetails
            {
                Status = 400,
                Title = "Аудитория не найдена",
                Detail = "Указанная аудитория не существует."
            });

        if (result.Error == "NumberConflict")
            return Conflict(new ProblemDetails
            {
                Status = 409,
                Title = "Конфликт номера заявки",
                Detail = "Не удалось создать уникальный номер. Повторите запрос."
            });

        return CreatedAtAction(nameof(GetById), new { id = result.Request!.Id },
            MapToResponse(result.Request));
    }

    [Authorize]
    [HttpGet]
    public async Task<ActionResult<List<RepairRequestResponse>>> GetAll()
    {
        var requests = await service.GetAllAsync();
        return Ok(requests.Select(MapToResponse).ToList());
    }

    [Authorize]
    [HttpGet("{id:int}")]
    public async Task<ActionResult<RepairRequestResponse>> GetById(int id)
    {
        var request = await service.GetByIdAsync(id);
        return request is null ? NotFound() : Ok(MapToResponse(request));
    }

    [Authorize(Roles = "Dispatcher")]
    [HttpPatch("{id:int}/assignee")]
    public async Task<ActionResult<RepairRequestResponse>> Assign(int id, AssignRepairRequestRequest request)
    {
        var result = await service.AssignAsync(id, request.AssigneeUserId);
        if (result.Request is null) return NotFound();

        if (result.Error is not null)
            return BadRequest(new ProblemDetails
            {
                Status = 400,
                Title = "Некорректное назначение исполнителя",
                Detail = result.Error
            });

        return Ok(MapToResponse(result.Request));
    }

    [Authorize(Roles = "Technician,Dispatcher")]
    [HttpPatch("{id:int}/status")]
    public async Task<ActionResult<RepairRequestResponse>> UpdateStatus(
        int id, UpdateRepairRequestStatusRequest request)
    {
        var item = await service.GetByIdAsync(id);
        if (item is null) return NotFound();

        var userId = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

        if (User.IsInRole("Dispatcher"))
        {
            if (request.Status != "Cancelled")
                return Forbid();

            if (item.Status != "New" && item.Status != "InProgress")
                return Conflict(new ProblemDetails
                {
                    Status = 409,
                    Title = "Невозможно отменить заявку",
                    Detail = "Диспетчер может отменить только заявку со статусом New или InProgress."
                });
        }
        else
        {
            if (item.AssigneeUserId != userId) return Forbid();

            var validTransition =
                (item.Status == "New" && request.Status == "InProgress") ||
                (item.Status == "InProgress" && request.Status == "Closed");

            if (!validTransition)
                return Conflict(new ProblemDetails
                {
                    Status = 409,
                    Title = "Недопустимый переход статуса",
                    Detail = "Техник может перевести назначенную ему заявку из New в InProgress, затем в Closed."
                });
        }

        var result = await service.UpdateStatusAsync(id, request.Status);
        if (result.Request is null) return NotFound();

        if (result.Error is not null)
            return Conflict(new ProblemDetails
            {
                Status = 409,
                Title = "Невозможно изменить статус",
                Detail = result.Error
            });

        return Ok(MapToResponse(result.Request));
    }

    private static RepairRequestResponse MapToResponse(RepairRequest request) => new()
    {
        Id = request.Id,
        Number = request.Number,
        Title = request.Title,
        Description = request.Description,
        Status = request.Status,
        ClassroomId = request.ClassroomId,
        CreatedByUserId = request.CreatedByUserId,
        AssigneeUserId = request.AssigneeUserId
    };
}
