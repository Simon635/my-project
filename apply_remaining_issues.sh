#!/bin/bash
set -euo pipefail

# Запускать из корня репозитория multimedia-repair.
if [[ ! -f "backend/backend.csproj" || ! -f "frontend/package.json" ]]; then
  echo "ОШИБКА: откройте терминал в корне multimedia-repair."
  exit 1
fi

echo "== 1/5: применяю изменения backend, frontend, SQL и документации =="

python3 - <<'PY'
from pathlib import Path
import shutil
import tempfile

ROOT = Path.cwd()
BACKUP = Path(tempfile.gettempdir()) / "multimedia-repair-issues-backup"
BACKUP.mkdir(exist_ok=True)

def backup(path):
    p = ROOT / path
    if p.exists() and p.is_file():
        dest = BACKUP / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(p, dest)

def write(path, content):
    backup(path)
    p = ROOT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content.strip() + "\n", encoding="utf-8")
    print("UPDATED", path)

def replace(path, old, new):
    p = ROOT / path
    if not p.exists():
        raise SystemExit(f"ОШИБКА: отсутствует файл {path}")
    text = p.read_text(encoding="utf-8")
    if old not in text:
        raise SystemExit(
            f"ОШИБКА: в {path} не найден ожидаемый фрагмент.\n"
            f"Ничего дальше не меняю. Резервные копии: {BACKUP}"
        )
    backup(path)
    p.write_text(text.replace(old, new, 1), encoding="utf-8")
    print("PATCHED", path)

# --- Справочники EF ---

write("backend/Models/Role.cs", """
namespace backend.Models;

public class Role
{
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
}
""")

write("backend/Models/RequestStatus.cs", """
namespace backend.Models;

public class RequestStatus
{
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
}
""")

replace(
    "backend/Models/User.cs",
    '    public string PasswordHash { get; set; } = string.Empty;\n',
    '    public string PasswordHash { get; set; } = string.Empty;\n'
    '    public Role RoleInfo { get; set; } = null!;\n'
)

replace(
    "backend/Models/RepairRequest.cs",
    '    public Classroom Classroom { get; set; } = null!;\n',
    '    public RequestStatus StatusInfo { get; set; } = null!;\n'
    '    public Classroom Classroom { get; set; } = null!;\n'
)

write("backend/Data/AppDbContext.cs", """
using backend.Models;
using Microsoft.EntityFrameworkCore;

namespace backend.Data;

public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<RepairRequest> RepairRequests => Set<RepairRequest>();
    public DbSet<Classroom> Classrooms => Set<Classroom>();
    public DbSet<User> Users => Set<User>();
    public DbSet<Role> Roles => Set<Role>();
    public DbSet<RequestStatus> Statuses => Set<RequestStatus>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Role>(entity =>
        {
            entity.ToTable("roles");
            entity.HasKey(x => x.Code);
            entity.Property(x => x.Code).HasColumnName("code").HasMaxLength(30);
            entity.Property(x => x.Name).HasColumnName("name").HasMaxLength(100).IsRequired();
            entity.HasData(
                new Role { Code = "Teacher", Name = "Преподаватель" },
                new Role { Code = "Dispatcher", Name = "Диспетчер" },
                new Role { Code = "Technician", Name = "Техник" }
            );
        });

        modelBuilder.Entity<RequestStatus>(entity =>
        {
            entity.ToTable("statuses");
            entity.HasKey(x => x.Code);
            entity.Property(x => x.Code).HasColumnName("code").HasMaxLength(20);
            entity.Property(x => x.Name).HasColumnName("name").HasMaxLength(100).IsRequired();
            entity.HasData(
                new RequestStatus { Code = "New", Name = "Новая" },
                new RequestStatus { Code = "InProgress", Name = "В работе" },
                new RequestStatus { Code = "Closed", Name = "Закрыта" },
                new RequestStatus { Code = "Cancelled", Name = "Отменена" }
            );
        });

        modelBuilder.Entity<Classroom>(entity =>
        {
            entity.ToTable("classrooms");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Id).HasColumnName("id").ValueGeneratedOnAdd();
            entity.Property(x => x.Name).HasColumnName("name").HasMaxLength(100).IsRequired();
            entity.HasIndex(x => x.Name).IsUnique();
            entity.HasData(
                new Classroom { Id = 205, Name = "Аудитория 205" },
                new Classroom { Id = 210, Name = "Аудитория 210" },
                new Classroom { Id = 215, Name = "Аудитория 215" }
            );
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.ToTable("users");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Id).HasColumnName("id").ValueGeneratedOnAdd();
            entity.Property(x => x.Login).HasColumnName("login").HasMaxLength(50).IsRequired();
            entity.Property(x => x.Name).HasColumnName("name").HasMaxLength(100).IsRequired();
            entity.Property(x => x.Role).HasColumnName("role").HasMaxLength(30).IsRequired();
            entity.Property(x => x.PasswordHash)
                .HasColumnName("password_hash")
                .HasMaxLength(200)
                .HasDefaultValue("")
                .IsRequired();
            entity.HasIndex(x => x.Login).IsUnique();

            entity.HasOne(x => x.RoleInfo)
                .WithMany()
                .HasForeignKey(x => x.Role)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasData(
                new User { Id = 5, Login = "teacher", Name = "Преподаватель", Role = "Teacher", PasswordHash = "" },
                new User { Id = 6, Login = "dispatcher", Name = "Диспетчер", Role = "Dispatcher", PasswordHash = "" },
                new User { Id = 7, Login = "technician", Name = "Техник", Role = "Technician", PasswordHash = "" }
            );
        });

        modelBuilder.Entity<RepairRequest>(entity =>
        {
            entity.ToTable("repair_requests");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Id).HasColumnName("id").ValueGeneratedOnAdd();
            entity.Property(x => x.Number).HasColumnName("number").HasMaxLength(30).IsRequired();
            entity.HasIndex(x => x.Number).IsUnique();
            entity.Property(x => x.Title).HasColumnName("title").HasMaxLength(100).IsRequired();
            entity.Property(x => x.Description).HasColumnName("description").HasMaxLength(500).IsRequired();
            entity.Property(x => x.Status).HasColumnName("status").HasMaxLength(20).HasDefaultValue("New").IsRequired();
            entity.Property(x => x.ClassroomId).HasColumnName("classroom_id");
            entity.Property(x => x.CreatedByUserId).HasColumnName("created_by_user_id");
            entity.Property(x => x.AssigneeUserId).HasColumnName("assignee_user_id");
            entity.Property(x => x.CreatedAt).HasColumnName("created_at")
                .HasColumnType("timestamp with time zone")
                .HasDefaultValueSql("CURRENT_TIMESTAMP");

            entity.HasIndex(x => x.Status).HasDatabaseName("idx_repair_requests_status");
            entity.HasIndex(x => x.ClassroomId).HasDatabaseName("idx_repair_requests_classroom");
            entity.HasIndex(x => x.CreatedAt).HasDatabaseName("idx_repair_requests_created_at");

            entity.HasOne(x => x.StatusInfo)
                .WithMany()
                .HasForeignKey(x => x.Status)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(x => x.Classroom)
                .WithMany(x => x.RepairRequests)
                .HasForeignKey(x => x.ClassroomId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(x => x.CreatedByUser)
                .WithMany(x => x.CreatedRequests)
                .HasForeignKey(x => x.CreatedByUserId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(x => x.AssigneeUser)
                .WithMany(x => x.AssignedRequests)
                .HasForeignKey(x => x.AssigneeUserId)
                .OnDelete(DeleteBehavior.SetNull);
        });
    }
}
""")

# --- API permissions and status transitions ---

write("backend/Controllers/RepairRequestsController.cs", """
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
""")

# /me returns display name as well as login and role.
replace(
    "backend/Controllers/AuthController.cs",
    """    public IActionResult Me()
    {
        return Ok(new
        {
            id = User.FindFirstValue(ClaimTypes.NameIdentifier),
            login = User.Identity?.Name,
            role = User.FindFirstValue(ClaimTypes.Role)
        });
    }
""",
    """    public async Task<IActionResult> Me()
    {
        var id = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        var user = await db.Users.AsNoTracking()
            .Where(x => x.Id == id)
            .Select(x => new { x.Id, x.Login, x.Name, x.Role })
            .FirstOrDefaultAsync();

        if (user is null) return Unauthorized();

        return Ok(new
        {
            id = user.Id,
            login = user.Login,
            name = user.Name,
            role = user.Role
        });
    }
"""
)

replace(
    "backend/Program.cs",
    '        ("dispatcher", "Dispatcher123!"),\n        ("technician", "Technician123!")\n',
    '        ("teacher", "Teacher123!"),\n        ("dispatcher", "Dispatcher123!"),\n        ("technician", "Technician123!")\n'
)

# --- SQL DDL and data ---

write("db/schema.sql", """
DROP TABLE IF EXISTS repair_requests;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS statuses;
DROP TABLE IF EXISTS roles;
DROP TABLE IF EXISTS classrooms;

CREATE TABLE roles (
    code VARCHAR(30) PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);

CREATE TABLE statuses (
    code VARCHAR(20) PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);

CREATE TABLE classrooms (
    id INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE users (
    id INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    login VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    role VARCHAR(30) NOT NULL REFERENCES roles(code),
    password_hash VARCHAR(200) NOT NULL DEFAULT '',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE repair_requests (
    id INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    number VARCHAR(30) NOT NULL UNIQUE,
    title VARCHAR(100) NOT NULL,
    description VARCHAR(500) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'New' REFERENCES statuses(code),
    classroom_id INTEGER NOT NULL REFERENCES classrooms(id),
    created_by_user_id INTEGER NOT NULL REFERENCES users(id),
    assignee_user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_repair_requests_status ON repair_requests(status);
CREATE INDEX idx_repair_requests_classroom ON repair_requests(classroom_id);
CREATE INDEX idx_repair_requests_created_at ON repair_requests(created_at ASC);
""")

write("db/seed.sql", """
INSERT INTO roles (code, name) VALUES
('Teacher', 'Преподаватель'),
('Dispatcher', 'Диспетчер'),
('Technician', 'Техник');

INSERT INTO statuses (code, name) VALUES
('New', 'Новая'),
('InProgress', 'В работе'),
('Closed', 'Закрыта'),
('Cancelled', 'Отменена');

INSERT INTO classrooms (id, name) VALUES
(205, 'Аудитория 205'),
(210, 'Аудитория 210'),
(215, 'Аудитория 215');

INSERT INTO users (id, login, name, role, password_hash) VALUES
(5, 'teacher', 'Преподаватель', 'Teacher', ''),
(6, 'dispatcher', 'Диспетчер', 'Dispatcher', ''),
(7, 'technician', 'Техник', 'Technician', '');

INSERT INTO repair_requests
    (id, number, title, description, status, classroom_id, created_by_user_id, assignee_user_id)
VALUES
(1, 'REQ-2026-001', 'Не работает проектор',
 'Проектор включается, но не выводит изображение.', 'New', 205, 5, NULL),
(2, 'REQ-2026-002', 'Проблема со звуком',
 'Во время занятия отсутствует звук в колонках.', 'InProgress', 210, 6, 7),
(3, 'REQ-2026-003', 'Неисправен экран',
 'Экран не реагирует на прикосновения.', 'Closed', 215, 5, 7);

SELECT setval(pg_get_serial_sequence('classrooms', 'id'),
              GREATEST((SELECT MAX(id) FROM classrooms), 1));
SELECT setval(pg_get_serial_sequence('users', 'id'),
              GREATEST((SELECT MAX(id) FROM users), 1));
SELECT setval(pg_get_serial_sequence('repair_requests', 'id'),
              GREATEST((SELECT MAX(id) FROM repair_requests), 1));
""")

# --- Frontend: remove mock data, role-gated creation and cancellation ---

write("frontend/src/ticketsStore.js", """
import { ref } from 'vue'

export const items = ref([])
""")

replace(
    "frontend/src/pages/TicketNew.vue",
    "import { createTicket, getTickets } from '../api/tickets'\nimport { items } from '../ticketsStore'\n",
    "import { createTicket } from '../api/tickets'\n"
)

replace(
    "frontend/src/pages/TicketNew.vue",
    "    const createdItem = await createTicket({",
    "    await createTicket({"
)

replace(
    "frontend/src/pages/TicketNew.vue",
    """    // Обновляем общий список данными из API.
    // Если повторная загрузка не удалась, всё равно сохраняем
    // полученную от API созданную запись в текущем интерфейсе.
    try {
      const data = await getTickets()
      items.value = data
    } catch {
      items.value.unshift(createdItem)
    }

""",
    ""
)

replace(
    "frontend/src/pages/TicketList.vue",
    '      <RouterLink to="/new" class="primary-button">Создать заявку</RouterLink>',
    "      <RouterLink v-if=\"['Teacher', 'Dispatcher'].includes(currentUser?.role)\" to=\"/new\" class=\"primary-button\">Создать заявку</RouterLink>"
)

replace(
    "frontend/src/components/TicketTable.vue",
    """          <div v-if="canChangeStatus(item)" class="ticket-actions">
""",
    """          <div
            v-if="currentUser?.role === 'Dispatcher' && ['New', 'InProgress'].includes(item.status)"
            class="ticket-actions"
          >
            <button
              type="button"
              class="secondary-button"
              @click="emit('change-status', item.id, 'Cancelled')"
            >
              Отменить заявку
            </button>
          </div>

          <div v-if="canChangeStatus(item)" class="ticket-actions">
"""
)

write("frontend/src/router.js", """
import { createRouter, createWebHistory } from 'vue-router'
import TicketList from './pages/TicketList.vue'
import TicketNew from './pages/TicketNew.vue'
import Login from './pages/Login.vue'
import { currentUser } from './api/auth'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', component: TicketList },
    {
      path: '/new',
      component: TicketNew,
      meta: { roles: ['Teacher', 'Dispatcher'] },
    },
    { path: '/login', component: Login },
  ],
})

router.beforeEach((to) => {
  const user = currentUser.value

  if (to.meta.roles && !user) return { path: '/login' }
  if (to.meta.roles && !to.meta.roles.includes(user.role)) return { path: '/' }
})

export default router
""")

# Remove only confirmed template/mock files; preserve local .env.
for name in (
    "backend/Controllers/WeatherForecastController.cs",
    "backend/WeatherForecast.cs",
    "backend/backend.http",
    "frontend/src/api/mockTickets.js",
):
    p = ROOT / name
    if p.exists():
        backup(name)
        p.unlink()
        print("DELETED", name)

example = ROOT / "frontend/.env.example"
if example.exists():
    backup("frontend/.env.example")
    lines = [
        line for line in example.read_text(encoding="utf-8").splitlines()
        if not line.startswith("VITE_USE_MOCK=")
    ]
    example.write_text("\n".join(lines).rstrip() + "\n", encoding="utf-8")
    print("CLEANED frontend/.env.example")

# --- Documentation ---

write("docs/role-matrix.md", """
# Матрица ролей и прав доступа

| Действие | Гость | Teacher | Dispatcher | Technician |
|---|---|---|---|---|
| Просмотр заявок | Запрещено | Разрешено | Разрешено | Разрешено |
| Создание заявки | Запрещено | Разрешено | Разрешено | Запрещено |
| Назначение техника | Запрещено | Запрещено | Разрешено | Запрещено |
| Отмена заявки | Запрещено | Запрещено | New и InProgress | Запрещено |
| New → InProgress | Запрещено | Запрещено | Запрещено | Только своей назначенной заявки |
| InProgress → Closed | Запрещено | Запрещено | Запрещено | Только своей назначенной заявки |

## Реализация контроля доступа

- Используется Cookie Authentication.
- Teacher и Dispatcher могут создавать заявки.
- Dispatcher назначает исполнителей и отменяет заявки со статусом New или InProgress.
- Technician изменяет статус только назначенной ему заявки.
- Для Technician разрешены переходы New → InProgress → Closed.
- При отсутствии авторизации сервер возвращает HTTP 401.
- При отсутствии прав сервер возвращает HTTP 403.
- Недопустимый переход статуса возвращает HTTP 409.
- Пароли хранятся в виде хешей PasswordHasher.
- Роли и статусы хранятся в справочных таблицах и проверяются внешними ключами.
""")

readme = ROOT / "README.md"
if readme.exists():
    text = readme.read_text(encoding="utf-8")
    heading = "## Учебные аккаунты"
    section = """
## Учебные аккаунты

Для локальной демонстрации после запуска backend:

| Роль | Логин | Пароль |
|---|---|---|
| Преподаватель | `teacher` | `Teacher123!` |
| Диспетчер | `dispatcher` | `Dispatcher123!` |
| Техник | `technician` | `Technician123!` |

Это демонстрационные данные учебного проекта. Не используйте их в production.
"""
    if heading not in text:
        backup("README.md")
        readme.write_text(text.rstrip() + "\n\n" + section.strip() + "\n", encoding="utf-8")
        print("UPDATED README.md")

lab10 = ROOT / "docs/reports/lab-10.md"
if lab10.exists():
    text = lab10.read_text(encoding="utf-8")
    heading = "## Пример LINQ-запроса и эквивалентного SQL"
    addition = """
## Пример LINQ-запроса и эквивалентного SQL

LINQ:

```csharp
await db.RepairRequests
    .AsNoTracking()
    .Where(x => x.Status == "New")
    .OrderByDescending(x => x.CreatedAt)
    .ToListAsync();
```

Эквивалентный SQL:

```sql
SELECT number, title, status, created_at
FROM repair_requests
WHERE status = 'New'
ORDER BY created_at DESC;
```
"""
    if heading not in text:
        backup("docs/reports/lab-10.md")
        lab10.write_text(text.rstrip() + "\n\n" + addition.strip() + "\n", encoding="utf-8")
        print("UPDATED docs/reports/lab-10.md")

write("docs/queries.sql", """
-- LR9, query 1: новые заявки, сначала самые недавно созданные.
SELECT number, title, status, created_at
FROM repair_requests
WHERE status = 'New'
ORDER BY created_at DESC;
""")

lab11 = ROOT / "docs/reports/lab-11.md"
if lab11.exists():
    text = lab11.read_text(encoding="utf-8")
    text = text.replace("учитель не может войти", "преподаватель может войти с демонстрационным аккаунтом teacher")
    text = text.replace("пароль преподавателя пуст", "пароль преподавателя задаётся при первом запуске")
    heading = "## Учебные аккаунты и права"
    addition = """
## Учебные аккаунты и права

- `teacher` / `Teacher123!` — создание заявок и просмотр.
- `dispatcher` / `Dispatcher123!` — создание заявок, назначение техника и отмена.
- `technician` / `Technician123!` — просмотр и изменение статуса собственной назначенной заявки.

Пароли хешируются при первом запуске backend, если поле password_hash пустое.
"""
    if heading not in text:
        text = text.rstrip() + "\n\n" + addition.strip() + "\n"
    backup("docs/reports/lab-11.md")
    lab11.write_text(text, encoding="utf-8")
    print("UPDATED docs/reports/lab-11.md")

print(f"Изменения записаны. Резервные копии исходных файлов: {BACKUP}")
PY

echo "== 2/5: проверяю backend =="
dotnet build backend/backend.csproj

echo "== 3/5: проверяю frontend =="
(
  cd frontend
  npm run build
)

echo "== 4/5: создаю EF migration =="
dotnet ef migrations add NormalizeRolesStatusesAndPasswordHash --project backend/backend.csproj

echo "== 5/5: проверяю diff =="
git diff --check
git status --short

echo
echo "ГОТОВО: файлы изменены, обе сборки проверены, миграция создана."
echo "ВАЖНО: dotnet ef database update НЕ запускался."
echo "Проверьте миграцию перед применением к базе."
