using Emily.Application;
using Emily.Domain;
using Emily.Infrastructure;
using Microsoft.Data.Sqlite;

internal static class StorageChecks
{
    public static async Task Run(string root, string scripts, Action<bool,string> check)
    {
        var data = Path.Combine(root, "ft07");
        var services = new FoundationServices(data, scripts, new FoundationDiagnostics(_ => { }));
        await using var transport = services.Transport;
        var store = services.Storage;
        var a = new FarmIdentity("save ' A");
        var b = new FarmIdentity("save B");
        var c = new FarmIdentity("save C");
        const string name = "D'Água; DROP TABLE farms; --";
        var time = new DateTimeOffset(2026, 12, 20, 23, 59, 59, TimeSpan.FromHours(-3));
        var utc = time.ToUniversalTime();
        const long id = long.MinValue;

        void Reject<T>(Action action, string label) where T : Exception
        {
            try { action(); }
            catch (T ex) when (ex is not SqliteException sql || sql.SqliteErrorCode == 19)
            {
                check(true, label);
                return;
            }
            throw new Exception(label);
        }

        Reject<InvalidOperationException>(() => store.FindFarm(a), "Read refused before bootstrap");
        Reject<InvalidOperationException>(() => store.BeginWrite(a), "Write refused before bootstrap");
        check(!Directory.Exists(data), "No implicit database creation");
        check(services.Database.Start().SchemaVersion == 11, "Storage starts on approved schema");
        check(store.FindFarm(a) == null && store.FindPlayer(a, id) == null, "Missing identities return no row");
        using (var unit = store.BeginWrite(a))
        {
            unit.Farm.Insert(name, "shared", time);
            unit.Players.Insert(id, "Ana", true, time);
            check(unit.Farm.Find() == new FarmRow(a, name, "shared", utc, utc, null), "Read own pending farm");
            check(unit.Players.Find(id)?.IsHost == true, "Read own pending player");
            check(store.FindFarm(a) == null && store.FindPlayer(a, id) == null, "WAL readers do not see uncommitted inserts");
            var players = unit.Players;
            unit.Commit();
            Reject<ObjectDisposedException>(() => unit.Commit(), "Commit only once");
            Reject<ObjectDisposedException>(() => players.Find(id), "Repository cannot outlive transaction");
        }
        check(store.FindFarm(a)?.Name == name, "SQL metacharacters stored literally");
        check(store.FindPlayer(a, id) == new PlayerRow(id, "Ana", true, utc, utc, null), "Signed player identity persists");
        check(store.FindFarm(a)?.FirstSeen.Offset == TimeSpan.Zero, "Stored UTC offset");
        using (var unit = store.BeginWrite(b))
        {
            unit.Farm.Insert(name, "individual", time);
            check(unit.Players.Find(id) == null, "No player leakage across farms");
            unit.Players.Insert(id, "Bia", false, time);
            unit.Commit();
        }
        check(store.FindPlayer(a,id)?.Name == "Ana" && store.FindPlayer(b,id)?.Name == "Bia",
            "Same name and player ID allowed across distinct saves");
        using (var unit = store.BeginWrite(c))
        {
            unit.Farm.Insert("C", "unknown", time);
            unit.Players.Insert(1, "C", true, time);
        }
        check(store.FindFarm(c) == null && store.FindPlayer(c,1) == null, "Dispose rolls back both repositories");
        using (var unit = store.BeginWrite(c))
        {
            unit.Farm.Insert("C", "unknown", time);
            unit.Players.Insert(1, "C", true, time);
            Reject<SqliteException>(() => unit.Players.Insert(2, "Other", true, time), "Existing single host constraint enforced");
            Reject<ObjectDisposedException>(() => unit.Commit(), "Caught constraint failure cannot commit partial work");
        }
        check(store.FindFarm(c) == null && store.FindPlayer(c,1) == null, "Failed player insert rolls back farm");
        using (var unit = store.BeginWrite(c))
            Reject<SqliteException>(() => unit.Players.Insert(1,"C",true,time), "No implicit farm on missing parent");
        using (var unit = store.BeginWrite(a))
            Reject<SqliteException>(() => unit.Farm.Insert("Other","unknown",time), "Duplicate save never overwrites farm");
        check(store.FindFarm(a)?.Name == name, "Original row survives duplicate insert");

        var results = await Task.WhenAll(Enumerable.Range(0, 2).Select(index => Task.Run(() =>
        {
            try
            {
                using var unit = store.BeginWrite(c);
                unit.Farm.Insert("F" + index, "unknown", time);
                unit.Players.Insert(index, "P" + index, true, time);
                unit.Commit();
                return index;
            }
            catch (SqliteException ex) when (ex.SqliteErrorCode == 19) { return -1; }
        })));
        var winner = results.Single(x => x >= 0);
        check(results.Count(x => x == -1) == 1, "Competing writers produce one commit");
        check(store.FindFarm(c)?.Name == "F" + winner && store.FindPlayer(c,winner)?.Name == "P" + winner &&
              store.FindPlayer(c,1-winner) == null, "No mixed data after competing writes");
        check(services.Database.Start().SchemaVersion == 11 && store.FindPlayer(a,id)?.Name == "Ana",
            "Bootstrap rerun preserves committed data");

        var path = Path.Combine(data, "emily.db");
        var bootstrap = new SqliteBootstrap(path, scripts);
        bootstrap.Initialize();
        using (var connection = bootstrap.OpenExisting())
        {
            long Pragma(string key)
            {
                using var cmd = connection.CreateCommand();
                cmd.CommandText = "PRAGMA " + key;
                return (long)cmd.ExecuteScalar()!;
            }
            check(Pragma("foreign_keys") == 1 && Pragma("busy_timeout") == 5000 && Pragma("synchronous") == 2,
                "Runtime connection enforces FK, timeout and FULL synchronization");
        }
        // SQLite accepts year zero, but it cannot be represented by DateTimeOffset.
        // Seed only this disposable fixture to force a materialization error after a write.
        using (var connection = bootstrap.OpenExisting())
        using (var cmd = connection.CreateCommand())
        {
            cmd.CommandText = @"UPDATE players SET first_seen_at = '0000-01-01T00:00:00Z'
                                WHERE farm_id = (SELECT id FROM farms WHERE game_save_id = $save)";
            cmd.Parameters.AddWithValue("$save", a.SaveId);
            check(cmd.ExecuteNonQuery() == 1, "Isolated read error fixture");
        }
        using (var unit = store.BeginWrite(a))
        {
            unit.Players.Insert(204, "pending", false, time);
            Reject<FormatException>(() => unit.Players.Find(id), "Unrepresentable player timestamp rejected");
            Reject<ObjectDisposedException>(() => unit.Commit(), "Failed query invalidates pending transaction");
        }
        check(store.FindPlayer(a,204) == null, "Read error rolls back earlier insert");
        using (var connection = bootstrap.OpenExisting())
        using (var cmd = connection.CreateCommand())
        {
            cmd.CommandText = "UPDATE farms SET first_seen_at = '0000-01-01T00:00:00Z' WHERE game_save_id = $save";
            cmd.Parameters.AddWithValue("$save", b.SaveId);
            check(cmd.ExecuteNonQuery() == 1, "Isolated farm read error fixture");
        }
        using (var unit = store.BeginWrite(b))
        {
            unit.Players.Insert(205, "pending", false, time);
            Reject<FormatException>(() => unit.Farm.Find(), "Unrepresentable farm timestamp rejected");
            Reject<ObjectDisposedException>(() => unit.Commit(), "Failed farm read invalidates transaction");
        }
        check(store.FindPlayer(b,205) == null, "Farm read error rolls back pending player");
        File.Move(path, path + ".saved");
        try
        {
            store.FindFarm(a);
            throw new Exception("Missing database silently recreated");
        }
        catch (SqliteException ex) when (ex.SqliteErrorCode == 14)
        {
            check(!File.Exists(path), "Runtime never recreates a missing database");
        }
    }
}
