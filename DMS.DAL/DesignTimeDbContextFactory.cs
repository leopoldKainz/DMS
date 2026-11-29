using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace DMS.DAL;

/// <summary>
/// Used only by the dotnet-ef tooling (e.g. "dotnet ef migrations add") so migrations can be
/// created without starting the API or reading its configuration. No connection is opened.
/// </summary>
public class DesignTimeDbContextFactory : IDesignTimeDbContextFactory<DmsDbContext>
{
    public DmsDbContext CreateDbContext(string[] args)
    {
        var options = new DbContextOptionsBuilder<DmsDbContext>()
            .UseNpgsql("Host=localhost;Database=dms_design_time")
            .Options;

        return new DmsDbContext(options);
    }
}
