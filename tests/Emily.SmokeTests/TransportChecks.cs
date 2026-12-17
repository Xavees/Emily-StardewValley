using System.Net;
using System.Net.Http.Json;
using Emily.Application;
using Emily.Infrastructure;

internal static class TransportChecks
{
    public static async Task Run(Action<bool,string> check)
    {
        if (OperatingSystem.IsWindows())
        {
            string synthetic = Guid.NewGuid().ToString("N");
            using (DiscordTransport.ReserveGateway(synthetic))
            {
                bool blocked = false;
                try { using var second = DiscordTransport.ReserveGateway(synthetic); }
                catch (InvalidOperationException) { blocked = true; }
                check(blocked, "Reject duplicate Windows Gateway lease");
                using var other = DiscordTransport.ReserveGateway(synthetic + "2");
                check(!other.SafeWaitHandle.IsClosed, "Allow independent test identity");
            }
            using var next = DiscordTransport.ReserveGateway(synthetic);
            check(!next.SafeWaitHandle.IsClosed, "Release Windows Gateway lease on stop");
        }
        check(DiscordTransport.Authorized(1,2,1,2) && !DiscordTransport.Authorized(1,2,null,2) &&
              !DiscordTransport.Authorized(1,2,3,2) && !DiscordTransport.Authorized(1,2,1,3), "Interaction scope");
        check(!DiscordTransport.Authorized(1,2,1,null), "Missing channel denied");
        check(!DiscordTransport.Authorized(1,9007199254740993UL,1,9007199254740992UL), "Distinct 64-bit channels denied");
        var session = new DiscordTransport.Session();
        await session.Connected(() => Task.FromResult(false));
        check(session.Ready && !session.Registered, "Failed registration stays unconfirmed");
        var registration = new TaskCompletionSource<bool>();
        var pending = session.Connected(() => registration.Task);
        await session.Connected(() => throw new Exception("Concurrent registration"));
        check(!session.Registered, "Registration pending");
        registration.SetResult(true);
        await pending;
        check(session.Registered && !session.UseWebhook("hybrid"), "Hybrid prefers ready Gateway");
        session.Disconnected();
        check(session.UseWebhook("hybrid") && !session.UseWebhook("gateway"), "Hybrid fallback before dispatch");
        await session.Connected(() => throw new Exception("Duplicate registration on resume"));
        check(session.Ready && session.Registered && !session.UseWebhook("hybrid"), "Resume preserves registration");

        var settings = new FoundationConfig { CommunicationMode="webhook", DiscordGuildId="123", DiscordChannelId="456" };
        string? hook = "https://discord.com/api/webhooks/123/dummy";
        var logs = new List<string>();
        var handler = new FakeDiscord();
        await using var transport = new DiscordTransport(logs.Add,
            key => key == "EMILY_DISCORD_WEBHOOK" ? hook : throw new Exception("Unexpected token lookup"), handler);
        await transport.Start(settings);
        await Reject(transport.PauseGatewayForTest());
        check(handler.Requests == 0 && transport.Status.Contains("mode=webhook"), "Pause limited to connected hybrid");
        await Reject(transport.Start(settings));
        check(transport.Status.Contains("mode=webhook"), "Duplicate start preserves session");
        check(handler.Requests == 0, "No automatic send");
        handler.Guild = "555";
        await Reject(transport.Test());
        check(handler.Posts == 0, "Deny wrong guild");
        handler.Guild = "123";
        handler.Channel = "333";
        await Reject(transport.Test());
        check(handler.Posts == 0, "Deny wrong channel");
        check(logs.Count(x => x == "DESTINATION_MISMATCH") == 2, "Report both destination mismatches");
        handler.Channel = "456";
        await transport.Test();
        check(handler.Posts == 1 && logs.Contains("Webhook test delivered"), "Confirmed delivery");
        handler.Result = 500;
        await Reject(transport.Test());
        check(handler.Posts == 2, "No retry on server failure");
        handler.Result = 0;
        await Reject(transport.Test());
        check(handler.Posts == 3, "No retry after ambiguous network failure");
        handler.Result = 201;
        await Reject(transport.Test());
        check(handler.Posts == 4 && logs.Count(x => x.Contains("delivered")) == 1, "Missing message ID");
        handler.Result = 429;
        await Reject(transport.Test());
        int requests = handler.Requests;
        await transport.Stop();
        await transport.Stop();
        await Reject(transport.Test());
        check(transport.Status.Contains("mode=stopped"), "Idempotent stop");
        await transport.Start(settings);
        await Reject(transport.Test());
        check(handler.Requests == requests && handler.Posts == 5, "Rate limit survives restart");
        await transport.Stop();
        hook = "https://discord.com/api/other/../webhooks/123/dummy";
        await Reject(transport.Start(settings));
        check(transport.Status.Contains("mode=stopped"), "Reject normalized webhook path");
        check(!string.Join("", logs).Contains("dummy"), "Sanitized transport logs");
        await transport.DisposeAsync();
        await Reject(transport.Start(settings));
        check(handler.Requests == requests, "Disposed transport remains stopped");
        await using var empty = new DiscordTransport(logs.Add, _ => null, new FakeDiscord());
        foreach (var mode in new[] { "disabled", "gateway", "hybrid", "webhook" })
        {
            await Reject(empty.Start(new FoundationConfig { CommunicationMode=mode, DiscordGuildId="123", DiscordChannelId="456" }));
            check(empty.Status.Contains("mode=stopped"), "Offline start rejected " + mode);
        }
    }

    private static async Task Reject(Task action)
    {
        try { await action; }
        catch (Exception ex) when (ex is InvalidOperationException or HttpRequestException) { return; }
        throw new Exception("Operation unexpectedly succeeded");
    }

    private sealed class FakeDiscord : HttpMessageHandler
    {
        public string Guild = "123", Channel = "456";
        public int Posts, Requests, Result = 200;
        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken ct)
        {
            Requests++;
            if (request.Method == HttpMethod.Get)
                return new(HttpStatusCode.OK) { Content = JsonContent.Create(new { guild_id=Guild, channel_id=Channel }) };
            Posts++;
            var payload = await request.Content!.ReadFromJsonAsync<System.Text.Json.JsonElement>(cancellationToken:ct);
            if (request.Method != HttpMethod.Post || request.RequestUri!.Query != "?wait=true" ||
                payload.GetProperty("allowed_mentions").GetProperty("parse").GetArrayLength() != 0)
                throw new Exception("Unsafe webhook request");
            if (Result == 0) throw new HttpRequestException("dummy");
            return new((HttpStatusCode)Result) { Content = Result == 200 ?
                JsonContent.Create(new { id="789", channel_id=Channel }) : JsonContent.Create(new { retry_after=30 }) };
        }
    }
}
