using Emily.Domain;

namespace Emily.Application;

// Each scope addresses exactly one save. Repositories never accept internal row IDs.
public sealed record FarmRow(FarmIdentity Identity, string Name, string EconomyMode,
    DateTimeOffset FirstSeen, DateTimeOffset LastSeen, DateTimeOffset? Archived);
public sealed record PlayerRow(long GamePlayerId, string Name, bool IsHost,
    DateTimeOffset FirstSeen, DateTimeOffset LastSeen, DateTimeOffset? Archived);

public interface IFarmRepository
{
    FarmRow? Find();
    void Insert(string name, string economyMode, DateTimeOffset seen);
}

public interface IPlayerRepository
{
    PlayerRow? Find(long gamePlayerId);
    void Insert(long gamePlayerId, string name, bool isHost, DateTimeOffset seen);
}

// Single-owner unit of work. Dispose without Commit rolls back all inserts.
// A failed query or insert invalidates the scope, even if the caller catches the error.
public interface IFarmTransaction : IDisposable
{
    IFarmRepository Farm { get; }
    IPlayerRepository Players { get; }
    // A missing acknowledgement alone cannot establish rollback. Check persisted identities
    // and values from a new scope before deciding whether another attempt is appropriate.
    void Commit();
}

public interface IFarmStorage
{
    FarmRow? FindFarm(FarmIdentity identity);
    PlayerRow? FindPlayer(FarmIdentity identity, long gamePlayerId);
    IFarmTransaction BeginWrite(FarmIdentity identity);
}
