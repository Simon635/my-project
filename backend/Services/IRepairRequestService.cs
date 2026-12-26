using backend.Dtos;
using backend.Models;

namespace backend.Services;

public interface IRepairRequestService
{
    Task<(RepairRequest? Request, string? Error)> CreateAsync(CreateRepairRequestRequest request, int createdByUserId);
    Task<List<RepairRequest>> GetAllAsync();
    Task<RepairRequest?> GetByIdAsync(int id);
    Task<(RepairRequest? Request, string? Error)> AssignAsync(int id, int assigneeUserId);
    Task<(RepairRequest? Request, string? Error)> UpdateStatusAsync(int id, string status);
}
