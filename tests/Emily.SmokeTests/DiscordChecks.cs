using Emily.Application;
using Emily.Infrastructure;

internal static class DiscordChecks
{
    public static void Run(string path, Action<bool, string> check)
    {
        const string token = "dummy-bot-secret";
        const string endpoint = "https://discord.com/api/webhooks/123/dummy-hook-secret";
        foreach (var mode in new[] { "disabled", "gateway", "webhook", "hybrid" })
        foreach (var bot in new[] { false, true })
        foreach (var hook in new[] { false, true })
        {
            var service = new LocalConfiguration(path, key => key switch
            {
                "EMILY_DISCORD_TOKEN" => bot ? token : "  ",
                "EMILY_DISCORD_WEBHOOK" => hook ? endpoint : null,
                _ => throw new Exception("Unexpected environment lookup")
            });
            var status = service.Inspect(new FoundationConfig
            {
                CommunicationMode = mode, DiscordGuildId = "123", DiscordChannelId = "456"
            });
            bool ready = mode == "disabled" || mode == "gateway" && bot ||
                         mode == "webhook" && hook || mode == "hybrid" && bot && hook;
            check(status == new ConfigurationStatus(mode, bot, hook, ready) &&
                  !status.ToString().Contains("dummy-"), $"{mode} bot={bot} hook={hook}");
        }

        foreach (var invalid in new[] { endpoint.Replace("https:", "http:"),
            endpoint.Replace("discord.com", "discord.com:8443"), endpoint + "?x=1",
            endpoint + "#fragment", endpoint.Replace("/123/", "/0/"), endpoint + "/extra" })
        {
            var service = new LocalConfiguration(path, key => key == "EMILY_DISCORD_WEBHOOK" ? invalid : null);
            var result = service.Inspect(new FoundationConfig { CommunicationMode = "webhook" });
            check(!result.WebhookValid && !result.CredentialsReady, "Reject invalid webhook");
        }

        var local = new LocalConfiguration(path, _ => null);
        foreach (var json in new[]
        {
            "{\"communicationMode\":\"gateway\",\"discordChannelId\":\"456\"}",
            "{\"communicationMode\":\"hybrid\",\"discordGuildId\":\"123\"}",
            "{\"discordGuildId\":\"0\"}", "{\"discordChannelId\":\"012\"}",
            "{\"discordChannelId\":\"18446744073709551616\"}",
            "{\"communicationMode\":\"disabled\",\"communicationMode\":\"webhook\"}",
            "{\"webhook\":\"dummy-hook-secret\"}"
        })
        {
            File.WriteAllText(path, json);
            try { local.LoadOrCreate(); throw new Exception("Invalid Discord configuration accepted"); }
            catch (InvalidOperationException ex)
            {
                check(!ex.Message.Contains("dummy-") && File.ReadAllText(path) == json,
                    "Reject and preserve invalid Discord configuration");
            }
        }
    }
}
