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
    private FoundationDiagnostics diagnostics = null!;
    private DiscordHost? discord;
    private FarmLifecycle? farms;
    private bool pendingFarm;
    private bool guestDiagnostic;
    private bool reported;
    public override void Entry(IModHelper helper)
    {
        var root=helper.DirectoryPath;
        diagnostics = new FoundationDiagnostics(messages.Enqueue);
        var services = new FoundationServices(Path.Combine(root,"foundation-data"), Path.Combine(root,"migrations"), diagnostics);
        configuration = services.Configuration;
        discord = new DiscordHost(services.Transport, diagnostics);
        farms = new FarmLifecycle(diagnostics, discord);
        helper.ConsoleCommands.Add("emily_diagnostics", "Local failure summary (no secrets)",
            (_, _) => Monitor.Log(diagnostics.Status, LogLevel.Info));
        helper.Events.GameLoop.SaveLoaded += OnLoaded;
        guestDiagnostic = Environment.GetEnvironmentVariable("EMILY_FT05_GUEST_TEST") == "1";
        if (guestDiagnostic)
        {
            helper.Events.Multiplayer.PeerConnected += OnPeerConnected;
            helper.Events.Multiplayer.PeerDisconnected += OnPeerDisconnected;
        }
        helper.ConsoleCommands.Add("emily_discord", "emily_discord status | start | test | stop", DiscordCommand);
        helper.Events.GameLoop.ReturnedToTitle += OnTitle;
        helper.ConsoleCommands.Add("emily_config","Configuration status (no secrets)",(command,args)=>ReportConfig());
        ReportConfig();
        helper.ConsoleCommands.Add("emily_status","Foundation status",(command,args)=>Report());
        startup=Task.Run(services.Database.Start);
        helper.Events.GameLoop.UpdateTicked += OnTick;
    }
    private void OnTick(object? sender, StardewModdingAPI.Events.UpdateTickedEventArgs e)
    {
        for (int n = 0; n < 10 && messages.TryDequeue(out var line); n++)
            Monitor.Log("EMILY | " + line, LogLevel.Info);
        if (pendingFarm && startup is { IsCompletedSuccessfully: true } && Context.IsWorldReady && Context.IsMainPlayer)
        {
            pendingFarm = false;
            _ = farms!.OpenAsync(databaseReady: true, hostReady: true);
        }
        if(reported || startup is not { IsCompleted:true }) return;
        reported = true;
        if (startup.Exception is { } error) diagnostics.Record(FoundationOperation.Database, error);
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
        var ready = farms is { Active: true } && Context.IsWorldReady && Context.IsMainPlayer;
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
        catch (Exception ex) { Monitor.Log("Discord configuration error | " + diagnostics.Record(FoundationOperation.Configuration, ex), LogLevel.Error); }
    }
    private void OnPeerConnected(object? sender, StardewModdingAPI.Events.PeerConnectedEventArgs e)
    {
        if (!Context.IsMainPlayer || e.Peer.IsHost || e.Peer.IsSplitScreen) return;
        var hasEmily = e.Peer.HasSmapi && e.Peer.GetMod(ModManifest.UniqueID) != null;
        messages.Enqueue(hasEmily ? "Guest joined with Emily" : "Guest joined without Emily");
    }
    private void OnPeerDisconnected(object? sender, StardewModdingAPI.Events.PeerDisconnectedEventArgs e)
    {
        if (Context.IsMainPlayer && !e.Peer.IsHost && !e.Peer.IsSplitScreen)
            messages.Enqueue("Guest left");
    }
    private void OnLoaded(object? sender, StardewModdingAPI.Events.SaveLoadedEventArgs e)
    {
        if (Context.IsMainPlayer) { pendingFarm = true; }
    }
    private void OnTitle(object? sender, StardewModdingAPI.Events.ReturnedToTitleEventArgs e)
    {
        pendingFarm = false;
        if (farms != null) _ = farms.CloseAsync();
    }
    protected override void Dispose(bool disposing)
    {
        if (disposing && farms != null)
        {
            Helper.Events.GameLoop.SaveLoaded -= OnLoaded;
            if (guestDiagnostic)
            {
                Helper.Events.Multiplayer.PeerConnected -= OnPeerConnected;
                Helper.Events.Multiplayer.PeerDisconnected -= OnPeerDisconnected;
            }
            Helper.Events.GameLoop.ReturnedToTitle -= OnTitle;
            Helper.Events.GameLoop.UpdateTicked -= OnTick;
            try
            {
                if (!farms.DisposeAsync().AsTask().Wait(TimeSpan.FromSeconds(2)))
                {
                    diagnostics.Record(FoundationOperation.Shutdown, new TimeoutException());
                    Monitor.Log("Farm module shutdown still pending.", LogLevel.Warn);
                }
            }
            catch (Exception ex)
            {
                Monitor.Log("Farm shutdown failed | " + diagnostics.Record(FoundationOperation.Shutdown, ex), LogLevel.Error);
            }
            while (messages.TryDequeue(out var line)) Monitor.Log("EMILY | " + line, LogLevel.Info);
            if (diagnostics.Last != null) Monitor.Log(diagnostics.Status, LogLevel.Warn);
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
            Monitor.Log("EMILY CONFIG INVALID | Discord disabled | "+diagnostics.Record(FoundationOperation.Configuration, ex),LogLevel.Error);
        }
    }
    private void Report()
    {
        if(startup is null || !startup.IsCompleted) { Monitor.Log("EMILY INITIALIZING",LogLevel.Info); return; }
        if(startup.IsCompletedSuccessfully) { var s=startup.Result; Monitor.Log($"EMILY READY | schema={s.SchemaVersion} | SQLite={s.NativeVersion}",LogLevel.Info); }
        else Monitor.Log("EMILY DISABLED: "+(startup.Exception?.GetBaseException().GetType().Name ?? "Cancelled"),LogLevel.Error);
    }
}
