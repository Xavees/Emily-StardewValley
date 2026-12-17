namespace Emily.Application;

public sealed class FoundationConfig
{
    public int Version { get; init; } = 1;
    public string CommunicationMode { get; init; } = "disabled";
    public string Locale { get; init; } = "pt-BR";
    public int PanelRefreshSeconds { get; init; } = 60;
    public string? DiscordGuildId { get; init; }
    public string? DiscordChannelId { get; init; }

    public void Validate()
    {
        if (Version != 1) throw new InvalidOperationException("Unsupported configuration version");
        if (CommunicationMode is not ("disabled" or "gateway" or "webhook" or "hybrid"))
            throw new InvalidOperationException("Invalid communication mode");
        if (Locale is not ("pt-BR" or "en")) throw new InvalidOperationException("Invalid locale");
        if (PanelRefreshSeconds is < 30 or > 300) throw new InvalidOperationException("Invalid panel refresh interval");
        if (!ValidId(DiscordGuildId) || !ValidId(DiscordChannelId)) throw new InvalidOperationException("Invalid Discord identifier");
        if ((CommunicationMode is "gateway" or "hybrid") && (DiscordGuildId is null || DiscordChannelId is null))
            throw new InvalidOperationException("Gateway requires guild and channel identifiers");
    }
    private static bool ValidId(string? value) => value is null ||
        (value.Length is >= 1 and <= 20 && value.All(c => c >= '0' && c <= '9') &&
         value[0] != '0' && ulong.TryParse(value, out var id) && id > 0);
}

// Intentionally contains no secret values.
public sealed record ConfigurationStatus(string Mode, bool TokenPresent, bool WebhookValid, bool CredentialsReady);
