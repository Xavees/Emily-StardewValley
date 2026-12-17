namespace Emily.Application;
public interface IDatabaseBootstrap { DatabaseStatus Initialize(); }
public sealed record DatabaseStatus(int SchemaVersion, string NativeVersion);
public sealed class FoundationService
{
    private readonly IDatabaseBootstrap database;
    public FoundationService(IDatabaseBootstrap database) => this.database = database;
    public DatabaseStatus Start() => database.Initialize();
}
