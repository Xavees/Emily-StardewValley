using Emily.Infrastructure;

// Development-only host: never uses the SMAPI data directory.
var root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Emily-StardewValley", "cli-data");
var configuration = new LocalConfiguration(Path.Combine(root, "config.json"));
// Explicit, in-memory diagnostics. Never overwrite the user's normal configuration.
Emily.Application.FoundationConfig? diagnostic = null;
if (args.Length == 3 && args[0] is "--test-gateway" or "--test-hybrid")
{
    diagnostic = new() { CommunicationMode = args[0] == "--test-hybrid" ? "hybrid" : "gateway",
        DiscordGuildId = args[1], DiscordChannelId = args[2] };
    try { diagnostic.Validate(); }
    catch (InvalidOperationException) { Console.Error.WriteLine("Invalid Discord IDs"); return 2; }
    args = Array.Empty<string>();
}
var adapter = new DiscordTransport(Console.WriteLine);
await using Emily.Application.IDiscordTransport discord = adapter;
bool fallbackAttempted = false;
async Task<int> Execute(string command)
{
    try
    {
        switch (command.ToLowerInvariant())
        {
            case "status":
                var db = new SqliteBootstrap(Path.Combine(root, "emily.db"), Path.Combine(AppContext.BaseDirectory, "migrations")).Initialize();
                Console.WriteLine($"EMILY READY | schema={db.SchemaVersion} | SQLite={db.NativeVersion}");
                break;
            case "config":
                var c = configuration.Inspect(diagnostic ?? configuration.LoadOrCreate());
                Console.WriteLine($"EMILY CONFIG | mode={c.Mode} | token_present={c.TokenPresent} | webhook_valid={c.WebhookValid} | credentials_ready={c.CredentialsReady} | transport={discord.Status}");
                break;
            case "discord-start":
                var settings=diagnostic ?? configuration.LoadOrCreate();
                await discord.Start(settings);
                Console.WriteLine(discord.Status); break;
            case "discord-stop": await discord.Stop(); break;
            case "discord-status": Console.WriteLine(discord.Status); break;
            case "discord-test": await discord.Test(); break;
            case "diagnose-fallback" when diagnostic?.CommunicationMode == "hybrid" && !fallbackAttempted:
                fallbackAttempted = true;
                await adapter.PauseGatewayForTest();
                Console.WriteLine("GATEWAY_PAUSED");
                try { await discord.Test(); }
                finally
                {
                    await discord.Stop();
                    Console.WriteLine("GATEWAY_RESTARTING");
                    await discord.Start(diagnostic);
                }
                break;
            case "path": Console.WriteLine(root); break;
            case "help": Console.WriteLine("status | config | path | discord-start | discord-stop | discord-status | discord-test | help | exit"); break;
            default: Console.Error.WriteLine("Unknown command. Use help."); return 2;
        }
        return 0;
    }
    catch (Exception ex)
    {
        // The interactive diagnostic runner consumes stdout, including failures.
        var output = diagnostic is null ? Console.Error : Console.Out;
        output.WriteLine("EMILY ERROR | " + ex.GetType().Name);
        return 1;
    }
}
if (args.Length > 0) return args.Length == 1 ? await Execute(args[0]) : 2;
Console.WriteLine("Emily - Stardew Valley | CLI development host (isolated data)");
await Execute("help");
while (true)
{
    Console.Write("emily> ");
    var line = Console.ReadLine();
    if (line is null || line.Trim().Equals("exit", StringComparison.OrdinalIgnoreCase)) break;
    if (!string.IsNullOrWhiteSpace(line)) await Execute(line.Trim());
}
return 0;
