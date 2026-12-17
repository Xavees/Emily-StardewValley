using System.Text.Json;
using Emily.Application;

namespace Emily.Infrastructure;

public sealed class LocalConfiguration
{
    private static readonly JsonSerializerOptions Options = new() { WriteIndented = true, PropertyNamingPolicy = JsonNamingPolicy.CamelCase };
    private static readonly HashSet<string> AllowedKeys = new(StringComparer.Ordinal)
    { "version", "communicationMode", "locale", "panelRefreshSeconds", "discordGuildId", "discordChannelId" };
    private readonly string path;
    private readonly Func<string, string?> environment;
    public LocalConfiguration(string path, Func<string, string?>? environment = null)
    {
        this.path = path;
        this.environment = environment ?? Environment.GetEnvironmentVariable;
    }
    public FoundationConfig LoadOrCreate()
    {
        if (!File.Exists(path))
        {
            Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(path))!);
            var temporary = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
            try
            {
                File.WriteAllText(temporary, JsonSerializer.Serialize(new FoundationConfig(), Options));
                try { File.Move(temporary, path); }
                catch (IOException) when (File.Exists(path)) { }
            }
            finally { if (File.Exists(temporary)) File.Delete(temporary); }
        }
        using var document = JsonDocument.Parse(File.ReadAllText(path));
        if (document.RootElement.ValueKind != JsonValueKind.Object) throw new InvalidOperationException("Configuration must be an object");
        var seen = new HashSet<string>(StringComparer.Ordinal);
        foreach (var property in document.RootElement.EnumerateObject())
            if (!AllowedKeys.Contains(property.Name) || !seen.Add(property.Name))
                throw new InvalidOperationException("Unknown or duplicate configuration field");
        var config = document.RootElement.Deserialize<FoundationConfig>(Options) ?? throw new InvalidOperationException("Missing configuration");
        config.Validate();
        return config;
    }
    public ConfigurationStatus Inspect(FoundationConfig config)
    {
        config.Validate();
        var token = environment("EMILY_DISCORD_TOKEN");
        bool tokenPresent = !string.IsNullOrWhiteSpace(token);
        bool webhookValid = ValidWebhook(environment("EMILY_DISCORD_WEBHOOK"));
        bool ready = config.CommunicationMode switch
        {
            "gateway" => tokenPresent, "webhook" => webhookValid,
            "hybrid" => tokenPresent && webhookValid, _ => true
        };
        return new(config.CommunicationMode, tokenPresent, webhookValid, ready);
    }
    internal static bool ValidWebhook(string? value)
    {
        if (value == null || value.Any(char.IsWhiteSpace) || value.Contains((char)92) ||
            !Uri.TryCreate(value, UriKind.Absolute, out var uri) || uri.Scheme != "https" ||
            !uri.Host.Equals("discord.com", StringComparison.OrdinalIgnoreCase) || !uri.IsDefaultPort ||
            uri.UserInfo.Length != 0 || uri.Query.Length != 0 || uri.Fragment.Length != 0) return false;
        if (!value.EndsWith(uri.AbsolutePath, StringComparison.Ordinal) ||
            value.IndexOf('/', 8) != value.Length - uri.AbsolutePath.Length) return false;
        var parts = uri.AbsolutePath.Split('/');
        return parts.Length == 5 && parts[1] == "api" && parts[2] == "webhooks" &&
            parts[3].Length > 0 && parts[3].All(c => c >= '0' && c <= '9') &&
            ulong.TryParse(parts[3], out var id) && id > 0 && parts[4].Length > 0 &&
            parts[4].All(c => (c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9') || c == '-' || c == '_');
    }
}
