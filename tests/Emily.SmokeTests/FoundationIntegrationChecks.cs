using Emily.Application;
using Emily.Domain;
using Emily.Infrastructure;
using System.Collections.Concurrent;

internal static class FoundationIntegrationChecks
{
    // Only this test module writes on open. No game event or network is involved.
    private sealed class Probe : IFarmModule
    {
        private readonly IFarmStorage storage;
        public readonly TaskCompletionSource<bool> Pending = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public int Opens, Closes, Disposals;
        public Probe(IFarmStorage storage) => this.storage = storage;

        public async Task OpenAsync(CancellationToken lifetime)
        {
            var step = ++Opens;
            using var unit = storage.BeginWrite(Save);
            unit.Farm.Insert("FT08", "unknown", DateTimeOffset.UnixEpoch);
            unit.Players.Insert(-7, "host", true, DateTimeOffset.UnixEpoch);
            if (step == 1)
            {
                Pending.SetResult(true);
                await Task.Delay(Timeout.Infinite, lifetime);
            }
            if (step == 2)
                unit.Players.Insert(-8, "second host", true, DateTimeOffset.UnixEpoch);
            lifetime.ThrowIfCancellationRequested();
            unit.Commit();
        }

        public Task CloseAsync() { Closes++; return Task.CompletedTask; }
        public ValueTask DisposeAsync() { Disposals++; return ValueTask.CompletedTask; }
    }

    private static readonly FarmIdentity Save = new("ft08-synthetic");
    private static readonly TimeSpan Limit = TimeSpan.FromSeconds(10);

    public static async Task Run(string root, string scripts, Action<bool,string> check)
    {
        var events = new ConcurrentQueue<string>();
        var diagnostics = new FoundationDiagnostics(events.Enqueue);
        var data = Path.Combine(root, "ft08", "foundation-data");
        var services = new FoundationServices(data, scripts, diagnostics);
        var storage = services.Storage;
        var probe = new Probe(storage);
        var discord = new DiscordHost(services.Transport, diagnostics);
        await using (var farms = new FarmLifecycle(diagnostics, probe, discord))
        {
            await farms.OpenAsync(false, true);
            check(probe.Opens == 0 && !Directory.Exists(data), "FT08 startup gate prevents storage access");
            services.Database.Start();
            await farms.OpenAsync(true, false);
            check(probe.Opens == 0 && storage.FindFarm(Save) == null, "FT08 non-host cannot trigger persistence");

            var opening = farms.OpenAsync(true, true);
            await probe.Pending.Task.WaitAsync(Limit);
            check(!farms.Active && storage.FindFarm(Save) == null, "FT08 pending open invisible to external reader");
            await Task.WhenAll(opening, farms.CloseAsync()).WaitAsync(Limit);
            check(probe.Closes == 1 && diagnostics.Last == null && storage.FindPlayer(Save, -7) == null,
                "FT08 title cancellation rolls back without false failure");

            await farms.OpenAsync(true, true).WaitAsync(Limit);
            check(diagnostics.Last == new FailureSnapshot(1, FoundationOperation.ModuleOpen, "SqliteException", null),
                "FT08 constraint violation classified once");
            check(farms.Active && probe.Closes == 2 && storage.FindFarm(Save) == null && storage.FindPlayer(Save, -7) == null,
                "FT08 failed module cleaned without partial rows or loss of session");
            await farms.CloseAsync().WaitAsync(Limit);
            check(probe.Closes == 2, "FT08 failed module not closed twice");

            await farms.OpenAsync(true, true).WaitAsync(Limit);
            check(farms.Active && storage.FindFarm(Save)?.Name == "FT08" && storage.FindPlayer(Save,-7)?.IsHost == true,
                "FT08 next session commits after cancellation and constraint failure");
            check(discord.Status.Contains("mode=stopped") && diagnostics.Last?.Count == 1,
                "FT08 persistence never starts Discord");
        }
        check(probe.Opens == 3 && probe.Closes == 3 && probe.Disposals == 1 && diagnostics.Last?.Count == 1,
            "FT08 active session disposed once");

        var fresh = new FoundationServices(data, scripts, new FoundationDiagnostics(events.Enqueue));
        await using var transport = fresh.Transport;
        fresh.Database.Start();
        check(fresh.Storage.FindPlayer(Save,-7)?.Name == "host" && fresh.Storage.FindPlayer(Save,-8) == null,
            "FT08 restart preserves only completed batch");
        var cli = Path.Combine(root, "ft08", "cli-data");
        using var output = new StringWriter();
        var exit = await CliSession.RunAsync(cli, new[] { "status" }, TextReader.Null, output, TextWriter.Null);
        var cliDb = new SqliteBootstrap(Path.Combine(cli,"emily.db"), scripts);
        check(exit == 0 && output.ToString().Contains("schema=11") && File.Exists(Path.Combine(cli,"emily.db")),
            "FT08 CLI initializes independent schema");
        cliDb.Initialize();
        check(new SqliteFarmStorage(cliDb).FindFarm(Save) == null && fresh.Storage.FindFarm(Save) != null,
            "FT08 no cross-host farm leakage");
    }
}
