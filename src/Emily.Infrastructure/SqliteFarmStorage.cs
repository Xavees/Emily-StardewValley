using System.Globalization;
using Dapper;
using Emily.Application;
using Emily.Domain;
using Microsoft.Data.Sqlite;

namespace Emily.Infrastructure;

internal sealed class SqliteFarmStorage : IFarmStorage
{
    private readonly Func<SqliteConnection> open;
    public SqliteFarmStorage(SqliteBootstrap bootstrap) : this(bootstrap.OpenExisting) { }
    internal SqliteFarmStorage(Func<SqliteConnection> open) => this.open = open;

    private const string Stamp = "yyyy-MM-dd'T'HH:mm:ss'Z'";
    private static string Utc(DateTimeOffset value) => value.UtcDateTime.ToString(Stamp, CultureInfo.InvariantCulture);
    private static DateTimeOffset Parse(string value) => DateTimeOffset.ParseExact(value, Stamp,
        CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal);

    private sealed record FarmData(string Name, string Mode, string First, string Last, string? Archived);
    private sealed record PlayerData(string Name, long Host, string First, string Last, string? Archived);

    private static FarmRow? ReadFarm(SqliteConnection db, SqliteTransaction? tx, FarmIdentity identity)
    {
        var row = db.QuerySingleOrDefault<FarmData>(@"
            SELECT name AS Name, economy_mode AS Mode, first_seen_at AS First,
                   last_seen_at AS Last, archived_at AS Archived
            FROM farms WHERE game_save_id = @SaveId", new { identity.SaveId }, tx);
        return row == null ? null : new FarmRow(identity, row.Name, row.Mode, Parse(row.First),
            Parse(row.Last), row.Archived == null ? null : Parse(row.Archived));
    }

    private static PlayerRow? ReadPlayer(SqliteConnection db, SqliteTransaction? tx, FarmIdentity identity, long id)
    {
        var row = db.QuerySingleOrDefault<PlayerData>(@"
            SELECT p.name AS Name, p.is_host AS Host, p.first_seen_at AS First,
                   p.last_seen_at AS Last, p.archived_at AS Archived
            FROM players p JOIN farms f ON f.id = p.farm_id
            WHERE f.game_save_id = @SaveId AND p.game_player_id = @Id", new { identity.SaveId, Id = id }, tx);
        return row == null ? null : new PlayerRow(id, row.Name, row.Host == 1, Parse(row.First),
            Parse(row.Last), row.Archived == null ? null : Parse(row.Archived));
    }

    public FarmRow? FindFarm(FarmIdentity identity)
    {
        using var db = open();
        return ReadFarm(db, null, identity);
    }

    public PlayerRow? FindPlayer(FarmIdentity identity, long gamePlayerId)
    {
        using var db = open();
        return ReadPlayer(db, null, identity, gamePlayerId);
    }

    public IFarmTransaction BeginWrite(FarmIdentity identity)
    {
        ArgumentNullException.ThrowIfNull(identity);
        return new Unit(open(), identity);
    }

    private sealed class Unit : IFarmTransaction, IFarmRepository, IPlayerRepository
    {
        private readonly FarmIdentity identity;
        private readonly SqliteConnection db;
        private readonly SqliteTransaction tx;
        private bool closed;

        public Unit(SqliteConnection db, FarmIdentity identity)
        {
            this.db = db;
            this.identity = identity;
            try { tx = db.BeginTransaction(deferred: false); }
            catch { db.Dispose(); throw; }
        }

        public IFarmRepository Farm => this;
        public IPlayerRepository Players => this;

        private void EnsureOpen()
        {
            if (closed) throw new ObjectDisposedException(nameof(IFarmTransaction));
        }

        // SQLite may still allow Commit after a failed statement or row conversion.
        // Close the entire scope even if the caller catches the original error.
        private T Execute<T>(Func<T> operation)
        {
            EnsureOpen();
            try { return operation(); }
            catch
            {
                Dispose();
                throw;
            }
        }

        FarmRow? IFarmRepository.Find() => Execute(() => ReadFarm(db, tx, identity));

        PlayerRow? IPlayerRepository.Find(long gamePlayerId) =>
            Execute(() => ReadPlayer(db, tx, identity, gamePlayerId));

        void IFarmRepository.Insert(string name, string economyMode, DateTimeOffset seen) =>
            Insert(@"INSERT INTO farms(game_save_id,name,economy_mode,first_seen_at,last_seen_at)
                     VALUES (@SaveId,@Name,@Mode,@Seen,@Seen)",
                new { identity.SaveId, Name = name, Mode = economyMode, Seen = Utc(seen) });

        void IPlayerRepository.Insert(long gamePlayerId, string name, bool isHost, DateTimeOffset seen) =>
            Insert(@"INSERT INTO players(farm_id,game_player_id,name,is_host,first_seen_at,last_seen_at)
                     VALUES ((SELECT id FROM farms WHERE game_save_id = @SaveId),@Id,@Name,@Host,@Seen,@Seen)",
                new { identity.SaveId, Id = gamePlayerId, Name = name, Host = isHost ? 1 : 0, Seen = Utc(seen) });

        private void Insert(string sql, object parameters) => Execute(() =>
        {
            var count = db.Execute(sql, parameters, tx);
            return count == 1 ? count : throw new InvalidOperationException("Expected one inserted row");
        });

        public void Commit()
        {
            EnsureOpen();
            try { tx.Commit(); }
            finally { Dispose(); }
        }

        public void Dispose()
        {
            if (closed) return;
            closed = true;
            try { tx.Dispose(); }
            finally { db.Dispose(); }
        }
    }
}
