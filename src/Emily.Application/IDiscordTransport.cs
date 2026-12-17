namespace Emily.Application;

public interface IDiscordTransport : IAsyncDisposable
{
    string Status { get; }
    Task Start(FoundationConfig settings);
    Task Test();
    Task Stop();
}
