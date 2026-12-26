using backend.Data;
using backend.Dtos;
using backend.Models;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace backend.Services;

public class RepairRequestService(AppDbContext db) : IRepairRequestService
{
    private static readonly string[] AllowedStatuses =
        ["New", "InProgress", "Closed", "Cancelled"];

    public async Task<(RepairRequest? Request, string? Error)> CreateAsync(
        CreateRepairRequestRequest request, int createdByUserId)
    {
        var classroomExists = await db.Classrooms
            .AnyAsync(x => x.Id == request.ClassroomId);

        if (!classroomExists)
            return (null, "ClassroomNotFound");

        var prefix = $"REQ-{DateTime.UtcNow.Year}-";

        var existingNumbers = await db.RepairRequests
            .Where(x => x.Number.StartsWith(prefix))
            .Select(x => x.Number)
            .ToListAsync();

        var lastSequence = existingNumbers
            .Select(x => int.TryParse(x[prefix.Length..], out var value) ? value : 0)
            .DefaultIfEmpty(0)
            .Max();

        var repairRequest = new RepairRequest
        {
            Number = $"{prefix}{lastSequence + 1:D3}",
            Title = request.Title,
            Description = request.Description,
            ClassroomId = request.ClassroomId,
            CreatedByUserId = createdByUserId,
            Status = "New",
            CreatedAt = DateTimeOffset.UtcNow
        };

        db.RepairRequests.Add(repairRequest);

        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException ex) when (
            ex.InnerException is PostgresException
            {
                SqlState: PostgresErrorCodes.UniqueViolation
            })
        {
            return (null, "NumberConflict");
        }

        return (repairRequest, null);
    }

    public async Task<List<RepairRequest>> GetAllAsync()
    {
        return await db.RepairRequests
            .AsNoTracking()
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();
    }

    public async Task<RepairRequest?> GetByIdAsync(int id)
    {
        return await db.RepairRequests
            .FirstOrDefaultAsync(x => x.Id == id);
    }

    public async Task<(RepairRequest? Request, string? Error)> AssignAsync(
        int id, int assigneeUserId)
    {
        var request = await GetByIdAsync(id);

        if (request is null)
            return (null, null);

        var assignee = await db.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.Id == assigneeUserId);

        if (assignee is null)
            return (request, "Пользователь не найден.");

        if (assignee.Role != "Technician")
            return (request, "Назначить исполнителем можно только техника.");

        request.AssigneeUserId = assigneeUserId;
        await db.SaveChangesAsync();

        return (request, null);
    }

    public async Task<(RepairRequest? Request, string? Error)> UpdateStatusAsync(
        int id, string status)
    {
        var request = await GetByIdAsync(id);

        if (request is null)
            return (null, null);

        if (!AllowedStatuses.Contains(status))
            return (request, "Недопустимый статус заявки");

        if (status == "InProgress" && request.AssigneeUserId is null)
            return (request, "Нельзя начать выполнение без назначенного исполнителя");

        request.Status = status;
        await db.SaveChangesAsync();

        return (request, null);
    }
}
