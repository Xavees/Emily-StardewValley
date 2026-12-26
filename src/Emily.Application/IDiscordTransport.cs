namespace Emily.Application;

public interface IDiscordTransport : IAsyncDisposable
{
    string Status { get; }
    Task Start(FoundationConfig settings, CancellationToken lifetime = default);
    Task Test();
    Task Stop();
}
