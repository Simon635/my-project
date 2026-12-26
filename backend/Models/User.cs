namespace backend.Models;

public class User
{
    public int Id { get; set; }
    public string Login { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public Role RoleInfo { get; set; } = null!;

    public ICollection<RepairRequest> CreatedRequests { get; set; } = [];
    public ICollection<RepairRequest> AssignedRequests { get; set; } = [];
}
