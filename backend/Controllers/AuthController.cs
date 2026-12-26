using System.Security.Claims;
using backend.Auth;
using backend.Data;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace backend.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController(
    AppDbContext db,
    PasswordHasher<backend.Models.User> hasher) : ControllerBase
{
    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginRequest request)
    {
        var user = await db.Users.FirstOrDefaultAsync(x => x.Login == request.Login);

        if (user is null || string.IsNullOrWhiteSpace(user.PasswordHash))
            return Unauthorized(new { message = "Неверный логин или пароль" });

        var result = hasher.VerifyHashedPassword(user, user.PasswordHash, request.Password);

        if (result == PasswordVerificationResult.Failed)
            return Unauthorized(new { message = "Неверный логин или пароль" });

        var claims = new List<Claim>
        {
            new Claim(ClaimTypes.NameIdentifier, user.Id.ToString()),
            new Claim(ClaimTypes.Name, user.Login),
            new Claim(ClaimTypes.Role, user.Role)
        };

        var identity = new ClaimsIdentity(
            claims,
            CookieAuthenticationDefaults.AuthenticationScheme);

        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            new ClaimsPrincipal(identity));

        return Ok(new
        {
            id = user.Id,
            login = user.Login,
            name = user.Name,
            role = user.Role
        });
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<IActionResult> Me()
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

    [Authorize]
    [HttpGet("technicians")]
    public async Task<IActionResult> Technicians()
    {
        var technicians = await db.Users
            .AsNoTracking()
            .Where(x => x.Role == "Technician")
            .Select(x => new
            {
                id = x.Id,
                name = x.Name,
                login = x.Login
            })
            .ToListAsync();

        return Ok(technicians);
    }

    [HttpPost("logout")]
    public async Task<IActionResult> Logout()
    {
        await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        return Ok(new { message = "Выход выполнен" });
    }
}
