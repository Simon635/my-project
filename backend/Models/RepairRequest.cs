namespace backend.Models;

public class RepairRequest
{
    public int Id { get; set; }
    public string Number { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public string Status { get; set; } = "New";
    public int ClassroomId { get; set; }
    public int CreatedByUserId { get; set; }
    public int? AssigneeUserId { get; set; }
    public DateTimeOffset CreatedAt { get; set; }

    public RequestStatus StatusInfo { get; set; } = null!;
    public Classroom Classroom { get; set; } = null!;
    public User CreatedByUser { get; set; } = null!;
    public User? AssigneeUser { get; set; }
}
