using StardewModdingAPI;
using Emily.Application;
using Emily.Infrastructure;
using System.Collections.Concurrent;
namespace Emily.Mod;
public sealed class ModEntry : StardewModdingAPI.Mod
{
    private Task<DatabaseStatus>? startup;
    private LocalConfiguration? configuration;
    private readonly ConcurrentQueue<string> messages = new();
    private DiscordHost? discord;
    private bool reported;
    public override void Entry(IModHelper helper)
    {
        var root=helper.DirectoryPath;
        configuration = new LocalConfiguration(Path.Combine(root,"foundation-data","config.json"));
        discord = new DiscordHost(new DiscordTransport(messages.Enqueue), messages.Enqueue);
        helper.ConsoleCommands.Add("emily_discord", "emily_discord status | start | test | stop", DiscordCommand);
        helper.Events.GameLoop.ReturnedToTitle += OnTitle;
        helper.ConsoleCommands.Add("emily_config","Configuration status (no secrets)",(command,args)=>ReportConfig());
        ReportConfig();
        var service=new FoundationService(new SqliteBootstrap(Path.Combine(root,"foundation-data","emily.db"),Path.Combine(root,"migrations")));
        helper.ConsoleCommands.Add("emily_status","Foundation status",(command,args)=>Report());
        startup=Task.Run(service.Start);
        helper.Events.GameLoop.UpdateTicked += OnTick;
    }
    private void OnTick(object? sender, StardewModdingAPI.Events.UpdateTickedEventArgs e)
    {
        for (int n = 0; n < 10 && messages.TryDequeue(out var line); n++)
            Monitor.Log("EMILY | " + line, LogLevel.Info);
        if(reported || startup is not { IsCompleted:true }) return;
        reported = true;
        Report();
    }
    private void DiscordCommand(string command, string[] args)
    {
        if (discord == null) return;
        var action = args.Length == 1 ? args[0].ToLowerInvariant() : "";
        if (action == "status") { Monitor.Log(discord.Status, LogLevel.Info); return; }
        if (action == "stop") { _ = discord.Stop(); return; }
        if (action is not ("start" or "test"))
        {
            Monitor.Log("emily_discord status | start | test | stop", LogLevel.Info);
            return;
        }
        var ready = startup is { IsCompletedSuccessfully: true } && Context.IsWorldReady && Context.IsMainPlayer;
        if (!ready)
        {
            Monitor.Log("Discord requires an initialized foundation and an active host.", LogLevel.Warn);
            return;
        }
        try
        {
            bool accepted = action == "start" ? discord.Start(ready, configuration!.LoadOrCreate()) : discord.Test(ready);
            if (!accepted) Monitor.Log("Discord busy. Command ignored.", LogLevel.Warn);
        }
        catch (Exception ex) { Monitor.Log("Discord configuration error | " + ex.GetType().Name, LogLevel.Error); }
    }
    private void OnTitle(object? sender, StardewModdingAPI.Events.ReturnedToTitleEventArgs e)
    {
        if (discord != null) _ = discord.Stop();
    }
    protected override void Dispose(bool disposing)
    {
        if (disposing && discord != null)
        {
            Helper.Events.GameLoop.ReturnedToTitle -= OnTitle;
            Helper.Events.GameLoop.UpdateTicked -= OnTick;
            if (!discord.DisposeAsync().AsTask().Wait(TimeSpan.FromSeconds(2)))
                Monitor.Log("Discord shutdown still pending.", LogLevel.Warn);
        }
        base.Dispose(disposing);
    }
    private void ReportConfig()
    {
        try
        {
            var status = configuration!.Inspect(configuration.LoadOrCreate());
            Monitor.Log($"EMILY CONFIG | mode={status.Mode} | token_present={status.TokenPresent} | webhook_valid={status.WebhookValid} | credentials_ready={status.CredentialsReady} | transport={discord?.Status}",LogLevel.Info);
        }
        catch(Exception ex)
        {
            Monitor.Log("EMILY CONFIG INVALID | Discord disabled | "+ex.GetType().Name,LogLevel.Error);
        }
    }
    private void Report()
    {
        if(startup is null || !startup.IsCompleted) { Monitor.Log("EMILY INITIALIZING",LogLevel.Info); return; }
        if(startup.IsCompletedSuccessfully) { var s=startup.Result; Monitor.Log($"EMILY READY | schema={s.SchemaVersion} | SQLite={s.NativeVersion}",LogLevel.Info); }
        else Monitor.Log("EMILY DISABLED: "+(startup.Exception?.GetBaseException().GetType().Name ?? "Cancelled"),LogLevel.Error);
    }
}
