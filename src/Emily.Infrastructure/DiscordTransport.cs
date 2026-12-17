using DSharpPlus;
using DSharpPlus.Entities;
using Emily.Application;
using System.Net.Http.Json;
using System.Text.Json;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Logging.Abstractions;

[assembly: System.Runtime.CompilerServices.InternalsVisibleTo("Emily.SmokeTests")]
[assembly: System.Runtime.CompilerServices.InternalsVisibleTo("Emily.Cli")]

namespace Emily.Infrastructure;

// One instance per host. Explicit start/stop; no automatic test messages.
public sealed class DiscordTransport : IDiscordTransport
{
    private readonly Action<string> log;
    private readonly SemaphoreSlim gate = new(1,1);
    private readonly HttpClient http;
    private readonly Func<string,string?> environment;
    private DateTimeOffset retryAt;
    private volatile DiscordClient? client;
    private volatile FoundationConfig? config;
    private string? webhook;
    private Semaphore? gatewayLease;
    internal static Semaphore ReserveGateway(string token)
    {
        // A Windows session-local kernel object. No token or identifier is written to disk.
        var key = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));
        var lease = new Semaphore(1, 1, @"LocalEmily.Gateway." + key, out var created);
        if (created) return lease;
        lease.Dispose();
        throw new InvalidOperationException("Gateway already in use");
    }
    internal sealed class Session
    {
        private int ready, registered, registering;
        public bool Ready => Volatile.Read(ref ready) != 0;
        public bool Registered => Volatile.Read(ref registered) != 0;
        public void Disconnected() => Volatile.Write(ref ready, 0);
        public bool UseWebhook(string mode) => mode == "webhook" || (mode == "hybrid" && !Ready);

        public async Task Connected(Func<Task<bool>> register)
        {
            Volatile.Write(ref ready, 1);
            if (Interlocked.CompareExchange(ref registering, 1, 0) != 0) return;
            try
            {
                if (!Registered && await register()) Volatile.Write(ref registered, 1);
            }
            finally { Volatile.Write(ref registering, 0); }
        }
    }
    private volatile Session session = new();
    private bool disposed;

    public DiscordTransport(Action<string> log) : this(log, Environment.GetEnvironmentVariable,
        new HttpClientHandler { AllowAutoRedirect = false }) { }

    internal DiscordTransport(Action<string> log, Func<string,string?> environment, HttpMessageHandler handler)
    {
        this.log = log;
        this.environment = environment;
        http = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(15) };
    }
    public string Status => $"mode={config?.CommunicationMode ?? "stopped"} | gateway_ready={session.Ready} | command_registered={session.Registered}";
    internal static bool Authorized(ulong guild, ulong channel, ulong? actualGuild, ulong? actualChannel) =>
        actualGuild == guild && actualChannel == channel;

    public async Task Start(FoundationConfig settings)
    {
        await gate.WaitAsync();
        bool starting = false;
        try
        {
            if(disposed) throw new ObjectDisposedException(nameof(DiscordTransport));
            if(config != null) throw new InvalidOperationException("Already started");
            settings.Validate();
            var mode = settings.CommunicationMode;
            if (mode == "disabled") throw new InvalidOperationException("Transport disabled");
            var hook = mode == "gateway" ? null : environment("EMILY_DISCORD_WEBHOOK");
            var token = mode == "webhook" ? null : environment("EMILY_DISCORD_TOKEN")?.Trim();
            if ((mode != "gateway" && !LocalConfiguration.ValidWebhook(hook)) ||
                (mode != "webhook" && string.IsNullOrEmpty(token)))
                throw new InvalidOperationException("Missing or invalid credentials");

            starting = true;
            var current = session;
            config = settings;
            webhook = hook;
            if(settings.CommunicationMode == "webhook") return;
            if (OperatingSystem.IsWindows())
            {
                try { gatewayLease = ReserveGateway(token!); }
                catch (InvalidOperationException) { log("Gateway already in use"); throw; }
            }
            var guild=ulong.Parse(settings.DiscordGuildId!); var channel=ulong.Parse(settings.DiscordChannelId!);
            var c=new DiscordClient(new DiscordConfiguration { Token=token!, LoggerFactory=NullLoggerFactory.Instance, TokenType=TokenType.Bot, Intents=DiscordIntents.Guilds, AutoReconnect=true });
            client=c;
            async Task Connected(bool resumed)
            {
                if (client != c) return;
                log(resumed ? "Gateway resumed" : "Gateway ready");
                try
                {
                    await current.Connected(async () =>
                    {
                        var g = await c.GetGuildAsync(guild);
                        if (client != c || g.Id != guild) return false;
                        await g.CreateApplicationCommandAsync(new DiscordApplicationCommand("emily-test","Teste de infraestrutura Emily"));
                        if (client == c) log("Guild command registered");
                        return true;
                    });
                }
                catch(Exception ex) { log("Registration failed: "+ex.GetType().Name); }
            }
            c.Ready += (_,_) => Connected(false);
            c.Resumed += (_,_) => Connected(true);
            c.SocketOpened += (_,_) => {
                if (client == c) log("Gateway socket opened");
                return Task.CompletedTask;
            };
            c.SocketErrored += (_,_) => {
                if (client == c) log("Gateway socket error");
                return Task.CompletedTask;
            };
            c.SocketClosed += (_,_) => {
                current.Disconnected();
                if (client == c) log("Gateway disconnected");
                return Task.CompletedTask;
            };
            bool CheckScope(DiscordInteraction interaction)
            {
                // Interaction IDs come from the payload even if the guild/channel cache is incomplete.
                var allowed = Authorized(guild, channel, interaction.GuildId, interaction.ChannelId);
                if (!allowed)
                    log($"SCOPE_DENIED guild_match={interaction.GuildId == guild} channel_match={interaction.ChannelId == channel}");
                return allowed;
            }
            c.InteractionCreated += async (_,e) => {
                if(client != c || e.Interaction.Type!=InteractionType.ApplicationCommand || e.Interaction.Data.Name!="emily-test") return;
                try { var b=new DiscordInteractionResponseBuilder().AsEphemeral();
                    var allowed = CheckScope(e.Interaction);
                    if(!allowed) b.WithContent("Canal nao autorizado");
                    else b.WithContent("Emily Gateway OK").AddComponents(new DiscordButtonComponent(ButtonStyle.Primary,"emily-test-button","Testar"));
                    await e.Interaction.CreateResponseAsync(InteractionResponseType.ChannelMessageWithSource,b);
                    if (allowed) log("Slash acknowledged");
                } catch(Exception ex) { log("Slash failed: "+ex.GetType().Name); }
            };
            c.ComponentInteractionCreated += async (_,e) => {
                if(client != c || e.Id!="emily-test-button") return;
                try {
                    var allowed = CheckScope(e.Interaction);
                    await e.Interaction.CreateResponseAsync(InteractionResponseType.ChannelMessageWithSource,
                        new DiscordInteractionResponseBuilder().AsEphemeral().WithContent(allowed ? "Emily botao OK" : "Canal nao autorizado"));
                    if (allowed) log("Button acknowledged");
                }
                catch(Exception ex) { log("Button failed: "+ex.GetType().Name); }
            };
            await c.ConnectAsync();
        }
        catch { if(starting) await StopCore(); throw; }
        finally { gate.Release(); }
    }
    public async Task Test()
    {
        await gate.WaitAsync();
        try {
            if(config==null) throw new InvalidOperationException("Not started");
            if(session.UseWebhook(config.CommunicationMode)) {
                // Choose transport before sending. Never retry an uncertain bot delivery via webhook.
                await SendWebhook(config, webhook!);
            } else {
                if(client==null || !session.Ready) throw new InvalidOperationException("Gateway not ready");
                var stage = "CHANNEL_LOOKUP";
                try
                {
                    var channel = ulong.Parse(config.DiscordChannelId!);
                    var guild = ulong.Parse(config.DiscordGuildId!);
                    var target = await client.GetChannelAsync(channel);
                    if (!Authorized(guild, channel, target.Guild?.Id, target.Id))
                    {
                        log("DESTINATION_MISMATCH");
                        throw new InvalidOperationException("Channel not authorized");
                    }
                    if (target.Guild?.CurrentMember is { } bot)
                    {
                        var permissions = target.PermissionsFor(bot);
                        log($"CHANNEL_ACCESS view={permissions.HasFlag(Permissions.AccessChannels)} send={permissions.HasFlag(Permissions.SendMessages)}");
                    }
                    stage = "MESSAGE_SEND";
                    await target.SendMessageAsync("Emily: teste de infraestrutura Bot");
                    log("Bot test delivered");
                }
                catch (DSharpPlus.Exceptions.DiscordException ex)
                {
                    log($"{stage} HTTP {ex.WebResponse?.ResponseCode}");
                    throw;
                }
            }
        } finally { gate.Release(); }
    }
    // CLI diagnostic only. Keep the hybrid destination and HTTP transport intact.
    internal async Task PauseGatewayForTest()
    {
        await gate.WaitAsync();
        try
        {
            if (config?.CommunicationMode != "hybrid" || client == null || !session.Ready)
                throw new InvalidOperationException("A connected hybrid session is required");
            var previous = client;
            client = null;
            session = new Session();
            try { await previous.DisconnectAsync(); }
            finally { previous.Dispose(); }
        }
        finally { gate.Release(); }
    }

    private async Task StopCore()
    {
        var c=client; client=null; session=new Session(); config=null; webhook=null;
        try { if(c!=null) await c.DisconnectAsync(); }
        catch(Exception ex) { log("Disconnect: "+ex.GetType().Name); }
        finally
        {
            try { c?.Dispose(); }
            finally { gatewayLease?.Dispose(); gatewayLease = null; }
        }
    }
    public async Task Stop() { await gate.WaitAsync(); try { await StopCore(); } finally { gate.Release(); } }
    public async ValueTask DisposeAsync()
    {
        await gate.WaitAsync();
        try
        {
            if (disposed) return;
            disposed = true;
            try { await StopCore(); }
            finally { http.Dispose(); }
        }
        finally { gate.Release(); }
    }

    private async Task SendWebhook(FoundationConfig settings, string url)
    {
        if (DateTimeOffset.UtcNow < retryAt) throw new InvalidOperationException("Webhook rate limited");
        if (settings.DiscordGuildId != null || settings.DiscordChannelId != null)
        {
            using var metadata = await http.GetAsync(url);
            await VerifyResponse(metadata);
            var data = await metadata.Content.ReadFromJsonAsync<JsonElement>();
            if (!Matches(data, "guild_id", settings.DiscordGuildId) ||
                !Matches(data, "channel_id", settings.DiscordChannelId))
            {
                log("DESTINATION_MISMATCH");
                throw new InvalidOperationException("Webhook destination not authorized");
            }
        }
        using var response = await http.PostAsJsonAsync(url+"?wait=true", new {
            content="Emily: teste de infraestrutura Webhook", allowed_mentions=new { parse=Array.Empty<string>() }
        });
        await VerifyResponse(response);
        var message = await response.Content.ReadFromJsonAsync<JsonElement>();
        if (!message.TryGetProperty("id", out var id) || !ulong.TryParse(id.GetString(), out var number) ||
            number == 0 || !Matches(message, "channel_id", settings.DiscordChannelId))
            throw new InvalidOperationException("Webhook delivery unconfirmed");
        log("Webhook test delivered");
    }

    private static bool Matches(JsonElement data, string key, string? expected) =>
        expected == null || (data.TryGetProperty(key, out var actual) && actual.GetString() == expected);

    private async Task VerifyResponse(HttpResponseMessage response)
    {
        if ((int)response.StatusCode == 429)
        {
            var now = DateTimeOffset.UtcNow;
            var header = response.Headers.RetryAfter;
            var delay = header?.Delta ?? (header?.Date - now);
            retryAt = now.AddMinutes(1);
            if (delay == null)
            {
                var data = await response.Content.ReadFromJsonAsync<JsonElement>();
                if (data.TryGetProperty("retry_after", out var value) && value.TryGetDouble(out var seconds))
                    delay = TimeSpan.FromSeconds(Math.Ceiling(seconds));
            }
            if (delay > TimeSpan.Zero) retryAt = now + delay.Value;
            log("Webhook rate limited");
        }
        response.EnsureSuccessStatusCode();
    }
}
