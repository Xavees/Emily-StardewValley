using Emily.Application;

namespace Emily.Infrastructure;

// Manual composition shared by the CLI and SMAPI. Each host owns its transport.
public sealed class FoundationServices
{
    public LocalConfiguration Configuration { get; }
    public FoundationService Database { get; }
    public IFarmStorage Storage { get; }
    public DiscordTransport Transport { get; }

    public FoundationServices(string dataDirectory, string migrations, FoundationDiagnostics diagnostics)
    {
        Configuration = new LocalConfiguration(Path.Combine(dataDirectory, "config.json"));
        var bootstrap = new SqliteBootstrap(Path.Combine(dataDirectory, "emily.db"), migrations);
        Database = new FoundationService(bootstrap);
        Storage = new SqliteFarmStorage(bootstrap);
        Transport = new DiscordTransport(diagnostics);
    }
}
