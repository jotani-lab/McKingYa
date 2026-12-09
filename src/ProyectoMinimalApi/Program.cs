var builder = WebApplication.CreateBuilder(args);

builder.Services.AddOpenApi();

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.MapGet("/health", () => Results.Ok(new { status = "api corriendo huss huss" }))
    .WithName("HealthCheck")
    .WithSummary("Comprueba que la API está disponible.");

app.Run();
