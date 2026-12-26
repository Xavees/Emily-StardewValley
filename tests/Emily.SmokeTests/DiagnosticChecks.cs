using Emily.Application;
using Emily.Infrastructure;
using System.Net;

internal static class DiagnosticChecks
{
    public static async Task Run(string root, string migrations, Action<bool,string> check)
    {
        var cli = Directory.CreateDirectory(Path.Combine(root, "ft06-cli")).FullName;
        var config = Path.Combine(cli, "config.json");
        const string invalid = "{\"communicationMode\":\"disabled\",\"ft06InvalidField\":\"FT06_PRIVATE_MARKER\"}";
        File.WriteAllText(config, invalid);
        using var output = new StringWriter();
        using var errors = new StringWriter();
        using var input = new StringReader("diagnostics\nconfig\nstatus\ndiagnostics\ndiagnostics\nexit\n");
        var code = await CliSession.RunAsync(cli, Array.Empty<string>(), input, output, errors);
        var transcript = output.ToString();
        const string expected = "EMILY DIAGNOSTICS | failures=1 | last=Configuration | type=InvalidOperationException";
        check(code == 0 && transcript.Contains("EMILY READY | schema=11 |"), "CLI database remains available after configuration failure");
        check(errors.ToString().Trim() == "EMILY ERROR | InvalidOperationException", "CLI reports exactly one configuration error");
        check(transcript.Contains("EMILY DIAGNOSTICS | failures=0") && transcript.Split(expected).Length == 3,
            "CLI repeated queries match SMAPI failure summary without counting twice");
        check(File.ReadAllText(config) == invalid && !transcript.Contains("FT06_PRIVATE_MARKER") && !transcript.Contains("ft06InvalidField"),
            "CLI preserves invalid configuration without echoing it");
        output.GetStringBuilder().Clear();
        check(await CliSession.RunAsync(cli, new[] { "diagnostics" }, TextReader.Null, output, errors) == 0 &&
            output.ToString().Trim() == "EMILY DIAGNOSTICS | failures=0", "New CLI session resets diagnostics");
        const string secret = "private-test-data";
        var events = new System.Collections.Concurrent.ConcurrentQueue<string>();
        var diagnostics = new FoundationDiagnostics(events.Enqueue);
        check(diagnostics.Last == null && diagnostics.Status == "EMILY DIAGNOSTICS | failures=0", "Fresh diagnostics");
        var failure = new HttpRequestException(secret, null, HttpStatusCode.Forbidden);
        diagnostics.Record(FoundationOperation.DiscordTest, new AggregateException(failure));
        check(diagnostics.Last == new FailureSnapshot(1, FoundationOperation.DiscordTest, "HttpRequestException", 403),
            "HTTP failure summary unwraps aggregate");
        check(!diagnostics.Status.Contains(secret) && diagnostics.Status.EndsWith("http=403"), "No exception message in diagnostics");
        Parallel.For(0, 500, _ => diagnostics.Record(FoundationOperation.Database, new IOException(secret)));
        check(diagnostics.Last == new FailureSnapshot(501, FoundationOperation.Database, "IOException", null),
            "Concurrent failures counted without stale HTTP status");

        var data = Path.Combine(root, "ft06");
        var services = new FoundationServices(data, migrations, diagnostics);
        var host = new DiscordHost(services.Transport, diagnostics);
        await using (var farms = new FarmLifecycle(diagnostics, host))
        {
            check(!Directory.Exists(data), "Composition has no filesystem side effects");
            check(services.Configuration.LoadOrCreate().CommunicationMode == "disabled" &&
                  File.Exists(Path.Combine(data, "config.json")), "Configuration uses injected directory");
            check(services.Database.Start().SchemaVersion == 11 && File.Exists(Path.Combine(data, "emily.db")),
                "Composed database uses isolated paths");
            await farms.OpenAsync(true, true);
            check(host.Test(farms.Active), "Schedule offline diagnostic");
            await host.Stop();
            check(diagnostics.Last == new FailureSnapshot(502, FoundationOperation.DiscordTest, "InvalidOperationException", null),
                "Shared host records failed operation once");
            check(events.Contains("Discord error | InvalidOperationException"), "Preserve diagnostic event format");
        }
        var broken = new FoundationDiagnostics(_ => throw new IOException(secret));
        await using (var farms = new FarmLifecycle(broken, new FaultyModule()))
        {
            await farms.OpenAsync(true, true);
            check(farms.Active, "Output failure does not block session");
            await farms.CloseAsync();
            check(!farms.Active && broken.Last?.Operation == FoundationOperation.LogOutput, "Output failure cannot block cleanup");
        }
        var moduleLog = new FoundationDiagnostics(events.Enqueue);
        await using (var farms = new FarmLifecycle(moduleLog, new FaultyModule()))
        {
            await farms.OpenAsync(true, true);
            await farms.CloseAsync();
            check(moduleLog.Last?.Operation == FoundationOperation.ModuleClose, "Module cleanup failure classified");
        }
        check(moduleLog.Last?.Count == 1 && !string.Join("", events).Contains(secret), "Separate diagnostics per host and private logs");
        check(diagnostics.Last?.Count == 502, "Second host cannot change the first summary");
    }

    private sealed class FaultyModule : IFarmModule
    {
        public Task OpenAsync(CancellationToken lifetime) => Task.CompletedTask;
        public Task CloseAsync() => throw new InvalidOperationException("private-test-data");
        public ValueTask DisposeAsync() => ValueTask.CompletedTask;
    }
}
