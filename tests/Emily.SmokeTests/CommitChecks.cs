using Emily.Application;
using Emily.Infrastructure;
using Microsoft.Data.Sqlite;
using SQLitePCL;

internal static partial class StorageProcessChecks
{
    private static FarmRow ExpectedFarm => new(Target, "target", "shared", Seen, Seen, null);
    private static PlayerRow ExpectedHost => new(-42, "owner", true, Seen, Seen, null);
    private static PlayerRow ExpectedGuest => new(99, "guest", false, Seen, Seen, null);

    // Test oracle for this exact batch only. Inspect all identities in a single snapshot.
    private static string Inspect(IFarmStorage store, PlayerRow expectedGuest)
    {
        using var scope = store.BeginWrite(Target);
        var farm = scope.Farm.Find();
        var host = scope.Players.Find(-42);
        var guest = scope.Players.Find(99);
        if (farm == null && host == null && guest == null) return "ABSENT";
        return farm == ExpectedFarm && host == ExpectedHost && guest == expectedGuest ? "MATCH" : "CONFLICT";
    }

    private static void Batch(IFarmTransaction tx)
    {
        tx.Farm.Insert("target", "shared", Seen);
        tx.Players.Insert(-42, "owner", true, Seen);
        tx.Players.Insert(99, "guest", false, Seen);
    }

    private static void CommitWorker(SqliteBootstrap bootstrap, string mode)
    {
        if (mode == "commit-inspect")
        {
            var result = Inspect(new SqliteFarmStorage(bootstrap), ExpectedGuest);
            using var db = bootstrap.OpenExisting();
            using var cmd = db.CreateCommand();
            cmd.CommandText = "SELECT (SELECT count(*) FROM farms), (SELECT count(*) FROM players)";
            using var rows = cmd.ExecuteReader();
            if (!rows.Read()) throw new InvalidOperationException("Missing counts");
            Console.WriteLine($"{result} {rows.GetInt64(0)} {rows.GetInt64(1)}");
            return;
        }
        if (mode is not ("commit-early" or "commit-late")) throw new ArgumentException(nameof(mode));

        // Signal from the SQLite callback itself, without re-entering SQLite or using a timer.
        // The test parent terminates this child while the Commit call is still on the stack.
        bool committing = false;
        void Pause()
        {
            if (!committing) return;
            Console.WriteLine("INSIDE " + mode);
            Console.Out.Flush();
            Console.ReadLine();
        }

        var store = new SqliteFarmStorage(() =>
        {
            var db = bootstrap.OpenExisting();
            if (mode == "commit-early")
                raw.sqlite3_commit_hook(db.Handle, _ => { Pause(); return 0; }, null);
            else
                raw.sqlite3_profile(db.Handle, new strdelegate_profile((_, sql, _) =>
                {
                    if (sql.Trim().TrimEnd(';').Equals("COMMIT", StringComparison.OrdinalIgnoreCase)) Pause();
                }), null);
            return db;
        });
        using var unit = store.BeginWrite(Target);
        Batch(unit);
        committing = true;
        unit.Commit();
        committing = false;
        Console.WriteLine("COMMIT RETURNED");
    }

    private static async Task<string?> InspectFresh(Guid session)
    {
        using var reader = Start(session, "commit-inspect");
        try
        {
            await reader.WaitForExitAsync().WaitAsync(Deadline);
            if (reader.ExitCode != 0) throw new InvalidOperationException("Commit verification failed");
            return await reader.StandardOutput.ReadLineAsync();
        }
        finally { await StopWorker(reader); }
    }

    private static async Task CheckCommit(string root, Guid session, Action<bool,string> check)
    {
        var bootstrap = Bootstrap(Path.Combine(root, "commit"));
        bootstrap.Initialize();
        var store = new SqliteFarmStorage(bootstrap);
        using (var seed = store.BeginWrite(Prior))
        {
            seed.Farm.Insert("prior", "unknown", Seen);
            seed.Players.Insert(-42, "prior host", true, Seen);
            seed.Commit();
        }

        // A definite, synchronous SQLite rejection is different from a lost acknowledgement.
        var attempts = 0;
        var veto = new SqliteFarmStorage(() =>
        {
            var db = bootstrap.OpenExisting();
            raw.sqlite3_commit_hook(db.Handle, _ => { attempts++; return 1; }, null);
            return db;
        });
        using (var unit = veto.BeginWrite(Target))
        {
            Batch(unit);
            bool rejected = false;
            try { unit.Commit(); }
            catch (SqliteException ex) when (ex.SqliteExtendedErrorCode == 531) { rejected = true; }
            check(rejected && attempts == 1, "SQLite commit veto propagated without automatic retry");
            bool closed = false;
            try { unit.Commit(); }
            catch (ObjectDisposedException) { closed = true; }
            check(closed && attempts == 1, "Rejected transaction cannot be recommitted");
        }
        check(await InspectFresh(session) == "ABSENT 1 1", "Veto leaves no partial batch");

        foreach (var mode in new[] { "commit-early", "commit-late" })
        {
            using var writer = Start(session, mode);
            try
            {
                var marker = await writer.StandardOutput.ReadLineAsync().WaitAsync(Deadline);
                check(marker == "INSIDE " + mode && !writer.HasExited, "Reached SQLite callback " + mode);
            }
            finally { await StopWorker(writer); }
            check(writer.ExitCode != 0 && await writer.StandardOutput.ReadLineAsync() == null,
                "No acknowledgement from interrupted writer " + mode);
            // No expected outcome or phase is sent to the verifier.
            var observed = await InspectFresh(session);
            check(observed == (mode == "commit-early" ? "ABSENT 1 1" : "MATCH 2 3"),
                $"Recovered {mode} state {observed}");
        }

        check(Inspect(store, ExpectedGuest with { Name = "unexpected" }) == "CONFLICT",
            "Same keys with different content are not proof of success");
        void RejectDuplicate(Action<IFarmTransaction> replay, string label)
        {
            using var unit = store.BeginWrite(Target);
            try { replay(unit); }
            catch (SqliteException ex) when (ex.SqliteExtendedErrorCode == 2067)
            {
                check(true, label);
                try { unit.Commit(); }
                catch (ObjectDisposedException) { check(true, label + " blocks partial commit"); return; }
            }
            throw new Exception("Unexpected duplicate handling: " + label);
        }

        RejectDuplicate(Batch, "Replay of confirmed farm batch rejected");
        RejectDuplicate(tx =>
        {
            tx.Players.Insert(100, "pending", false, Seen);
            tx.Players.Insert(99, "guest", false, Seen);
        }, "Duplicate player rejected");
        RejectDuplicate(tx => tx.Players.Insert(99, "replacement", false, Seen), "Conflicting player rejected");
        check(store.FindPlayer(Target, 100) == null, "Replay rolls back companion insert");
        check(await InspectFresh(session) == "MATCH 2 3" && PriorIntact(store),
            "Fresh process confirms unchanged counts and content after replays");
    }
}
