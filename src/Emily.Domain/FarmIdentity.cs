namespace Emily.Domain;
public sealed record FarmIdentity
{
    public string SaveId { get; }
    public FarmIdentity(string saveId) => SaveId = !string.IsNullOrWhiteSpace(saveId) ? saveId : throw new ArgumentException("Save ID required", nameof(saveId));
}
