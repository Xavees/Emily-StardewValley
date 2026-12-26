using Emily.Infrastructure;
using Emily.Application;

// Development-only host: never uses the SMAPI data directory.
var root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Emily-StardewValley", "cli-data");
return await CliSession.RunAsync(root, args, Console.In, Console.Out, Console.Error);

internal static class CliSession
{
    // Tests supply a disposable directory and streams without changing process-wide settings.
    internal static async Task<int> RunAsync(string root, string[] args, TextReader input, TextWriter output, TextWriter errors)
    {
        // Explicit, in-memory diagnostics. Never overwrite the user's normal configuration.
        Emily.Application.FoundationConfig? diagnostic = null;
        if (args.Length == 3 && args[0] is "--test-gateway" or "--test-hybrid")
        {
            diagnostic = new() { CommunicationMode = args[0] == "--test-hybrid" ? "hybrid" : "gateway",
                DiscordGuildId = args[1], DiscordChannelId = args[2] };
            try { diagnostic.Validate(); }
            catch (InvalidOperationException) { errors.WriteLine("Invalid Discord IDs"); return 2; }
            args = Array.Empty<string>();
        }
        var diagnostics = new FoundationDiagnostics(output.WriteLine);
        var services = new FoundationServices(root, Path.Combine(AppContext.BaseDirectory, "migrations"), diagnostics);
        var configuration = services.Configuration;
        var adapter = services.Transport;
        await using Emily.Application.IDiscordTransport discord = adapter;
        bool fallbackAttempted = false;
        async Task<int> Execute(string command)
        {
            var operation = FoundationOperation.Configuration;
            try
            {
                switch (command.ToLowerInvariant())
                {
                    case "status":
                        operation = FoundationOperation.Database;
                        var db = services.Database.Start();
                        output.WriteLine($"EMILY READY | schema={db.SchemaVersion} | SQLite={db.NativeVersion}");
                        break;
                    case "config":
                        var c = configuration.Inspect(diagnostic ?? configuration.LoadOrCreate());
                        output.WriteLine($"EMILY CONFIG | mode={c.Mode} | token_present={c.TokenPresent} | webhook_valid={c.WebhookValid} | credentials_ready={c.CredentialsReady} | transport={discord.Status}");
                        break;
                    case "discord-start":
                        var settings=diagnostic ?? configuration.LoadOrCreate();
                        operation = FoundationOperation.DiscordStart;
                        await discord.Start(settings);
                        output.WriteLine(discord.Status); break;
                    case "discord-stop": operation = FoundationOperation.DiscordStop; await discord.Stop(); break;
                    case "discord-status": output.WriteLine(discord.Status); break;
                    case "discord-test": operation = FoundationOperation.DiscordTest; await discord.Test(); break;
                    case "diagnostics": output.WriteLine(diagnostics.Status); break;
                    case "diagnose-fallback" when diagnostic?.CommunicationMode == "hybrid" && !fallbackAttempted:
                        fallbackAttempted = true;
                        operation = FoundationOperation.Fallback;
                        await adapter.PauseGatewayForTest();
                        output.WriteLine("GATEWAY_PAUSED");
                        try { await discord.Test(); }
                        finally
                        {
                            await discord.Stop();
                            output.WriteLine("GATEWAY_RESTARTING");
                            await discord.Start(diagnostic);
                        }
                        break;
                    case "path": output.WriteLine(root); break;
                    case "help": output.WriteLine("status | config | path | diagnostics | discord-start | discord-stop | discord-status | discord-test | help | exit"); break;
                    default: errors.WriteLine("Unknown command. Use help."); return 2;
                }
                return 0;
            }
            catch (Exception ex)
            {
                // The interactive diagnostic runner consumes stdout, including failures.
                var destination = diagnostic is null ? errors : output;
                destination.WriteLine("EMILY ERROR | " + diagnostics.Record(operation, ex));
                return 1;
            }
        }
        if (args.Length > 0) return args.Length == 1 ? await Execute(args[0]) : 2;
        output.WriteLine("Emily - Stardew Valley | CLI development host (isolated data)");
        await Execute("help");
        while (true)
        {
            output.Write("emily> ");
            var line = input.ReadLine();
            if (line is null || line.Trim().Equals("exit", StringComparison.OrdinalIgnoreCase)) break;
            if (!string.IsNullOrWhiteSpace(line)) await Execute(line.Trim());
        }
        return 0;
    }
}
