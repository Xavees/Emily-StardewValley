using Emily.Application;
using Emily.Domain;
using Emily.Infrastructure;
using Microsoft.Data.Sqlite;
using System.Diagnostics;

internal static partial class StorageProcessChecks
{
    private static readonly FarmIdentity Prior = new("previous-save");
    private static readonly FarmIdentity Target = new("interrupted-save");
    private static readonly DateTimeOffset Seen = DateTimeOffset.FromUnixTimeSeconds(1700000000);
    private const int PayloadSize = 4 * 1024 * 1024;
    private static readonly TimeSpan Deadline = TimeSpan.FromSeconds(30);

    private static SqliteBootstrap Bootstrap(string directory) =>
        new(Path.Combine(directory, "emily.db"), Path.Combine(AppContext.BaseDirectory, "migrations"));

    private static bool PriorIntact(IFarmStorage store) =>
        store.FindFarm(Prior)?.Name == "prior" && store.FindPlayer(Prior, -42)?.Name == "prior host";

    // Only the parent creates the test database. Never take a database path from the command line.
    internal static void Worker(Guid session, string mode)
    {
        var directory = Path.Combine(Path.GetTempPath(), "emily-smoke-" + session.ToString("N"),
            mode.StartsWith("commit-", StringComparison.Ordinal) ? "commit" : "processes");
        if (!File.Exists(Path.Combine(directory, "emily.db"))) throw new InvalidOperationException("Missing test database");
        var bootstrap = Bootstrap(directory);
        if (bootstrap.Initialize().SchemaVersion != 11) throw new InvalidOperationException("Schema mismatch");
        var store = new SqliteFarmStorage(bootstrap);

        if (!PriorIntact(store)) throw new InvalidOperationException("Prior commit lost");
        if (mode.StartsWith("commit-", StringComparison.Ordinal))
        {
            CommitWorker(bootstrap, mode);
            return;
        }
        if (mode is "verify-absent" or "verify-committed")
        {
            bool committed = mode == "verify-committed";
            var farm = store.FindFarm(Target);
            var host = store.FindPlayer(Target, -42);
            var payload = store.FindPlayer(Target, 99);
            if (committed
                ? farm?.Name != "target" || host?.Name != "target host" || host.IsHost != true ||
                  payload?.Name != new string('z', PayloadSize)
                : farm != null || host != null || payload != null)
                throw new InvalidOperationException("Unexpected recovery state");
            using var db = bootstrap.OpenExisting();
            using var cmd = db.CreateCommand();
            cmd.CommandText = "SELECT (SELECT COUNT(*) FROM farms), (SELECT COUNT(*) FROM players)";
            using var rows = cmd.ExecuteReader();
            if (!rows.Read() || rows.GetInt64(0) != (committed ? 2 : 1) || rows.GetInt64(1) != (committed ? 3 : 1))
                throw new InvalidOperationException("Partial transaction");
            Console.WriteLine("VERIFIED");
            return;
        }
        if (mode is not ("pending" or "confirmed")) throw new ArgumentException(nameof(mode));

        // Keep a reader on the old snapshot so Commit cannot checkpoint away the evidence.
        using var reader = bootstrap.OpenExisting();
        using var snapshot = reader.BeginTransaction(deferred: true);
        using var read = reader.CreateCommand();
        read.Transaction = snapshot;
        read.CommandText = "SELECT COUNT(*) FROM farms";
        if ((long)read.ExecuteScalar()! != 1) throw new InvalidOperationException("Expected one farm");
        using var unit = store.BeginWrite(Target);
        unit.Farm.Insert("target", "shared", Seen);
        unit.Players.Insert(-42, "target host", true, Seen);
        // Exceed the normal SQLite page cache to exercise recovery of uncommitted WAL frames.
        unit.Players.Insert(99, new string('z', PayloadSize), false, Seen);
        if (mode == "confirmed") unit.Commit();
        if ((long)read.ExecuteScalar()! != 1) throw new InvalidOperationException("Reader snapshot changed");
        Console.WriteLine("READY " + mode);
        Console.Out.Flush();
        Console.ReadLine(); // Parent terminates this process without running managed cleanup.
    }

    private static Process Start(Guid session, string mode)
    {
        var start = new ProcessStartInfo(Environment.ProcessPath!)
        {
            UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardInput = true, RedirectStandardOutput = true
        };
        if (Path.GetFileNameWithoutExtension(start.FileName).Equals("dotnet", StringComparison.OrdinalIgnoreCase))
            start.ArgumentList.Add(typeof(StorageProcessChecks).Assembly.Location);
        start.Environment.Remove("EMILY_DISCORD_TOKEN");
        start.Environment.Remove("EMILY_DISCORD_WEBHOOK");
        start.ArgumentList.Add("--ft07-worker");
        start.ArgumentList.Add(session.ToString("N"));
        start.ArgumentList.Add(mode);
        return Process.Start(start) ?? throw new InvalidOperationException("Cannot start SQLite test worker");
    }

    private static async Task StopWorker(Process worker)
    {
        if (!worker.HasExited) worker.Kill();
        await worker.WaitForExitAsync().WaitAsync(Deadline);
    }

    public static async Task Run(string root, Action<bool,string> check)
    {
        var session = Guid.ParseExact(Path.GetFileName(root)["emily-smoke-".Length..], "N");
        var directory = Path.Combine(root, "processes");
        var bootstrap = Bootstrap(directory);
        bootstrap.Initialize();
        var store = new SqliteFarmStorage(bootstrap);
        using (var seed = store.BeginWrite(Prior))
        {
            seed.Farm.Insert("prior", "unknown", Seen);
            seed.Players.Insert(-42, "prior host", true, Seen);
            seed.Commit();
        }

        foreach (var mode in new[] { "pending", "confirmed" })
        {
            bool committed = mode == "confirmed";
            using var writer = Start(session, mode);
            try
            {
                check(await writer.StandardOutput.ReadLineAsync().WaitAsync(Deadline) == "READY " + mode,
                    "Separate writer reached " + mode + " with stable reader snapshot");
                var wal = new FileInfo(Path.Combine(directory, "emily.db-wal"));
                check(wal.Exists && wal.Length > 4096, $"WAL contains {mode} pages ({wal.Length} bytes)");
                check(PriorIntact(store) && (store.FindFarm(Target) != null) == committed &&
                    (store.FindPlayer(Target,-42) != null) == committed, "Cross-process visibility " + mode);
                if (!committed)
                {
                    var timer = Stopwatch.StartNew();
                    try
                    {
                        using var competing = store.BeginWrite(Prior);
                        throw new InvalidOperationException("Writer lock bypassed");
                    }
                    catch (SqliteException ex) when (ex.SqliteErrorCode == 5)
                    {
                        timer.Stop();
                        check(timer.ElapsedMilliseconds is >= 4500 and < 12000 && !writer.HasExited,
                            $"SQLITE_BUSY after {timer.ElapsedMilliseconds} ms with writer still active");
                    }
                    check(PriorIntact(store) && store.FindFarm(Target) == null, "Reads still isolated after timeout");
                }
                check(!writer.HasExited, "Worker alive before forced exit " + mode);
            }
            finally { await StopWorker(writer); }
            check(writer.ExitCode != 0, "Forced process exit " + mode);

            // No parent connection may reopen the file before this fresh process performs recovery.
            using var verifier = Start(session, committed ? "verify-committed" : "verify-absent");
            try
            {
                await verifier.WaitForExitAsync().WaitAsync(Deadline);
                check(verifier.ExitCode == 0 && await verifier.StandardOutput.ReadLineAsync() == "VERIFIED",
                    "Fresh process verifies integrity, schema, counts and content after " + mode);
            }
            finally { await StopWorker(verifier); }
        }

        using (var next = store.BeginWrite(Target))
        {
            next.Players.Insert(101, "after recovery", false, Seen);
            next.Commit();
        }
        check(store.FindPlayer(Target,101)?.Name == "after recovery" && PriorIntact(store),
            "Original process resumes writes after both interruptions");
        check(bootstrap.Initialize().SchemaVersion == 11, "Final integrity and foreign keys after recovery");
        await CheckCommit(root, session, check);
    }
}
