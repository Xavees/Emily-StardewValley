namespace Emily.Application;

// Only the caller inspects the game's state. Network work runs outside the game loop.
public sealed class DiscordHost : IFarmModule
{
    private readonly IDiscordTransport transport;
    private readonly FoundationDiagnostics diagnostics;
    private readonly object sync = new();
    private Task operation = Task.CompletedTask;
    private bool stopping, disposed;
    private CancellationToken farmLifetime;

    public DiscordHost(IDiscordTransport transport, Action<string> report)
        : this(transport, new FoundationDiagnostics(report)) { }

    public DiscordHost(IDiscordTransport transport, FoundationDiagnostics diagnostics)
    {
        this.transport = transport;
        this.diagnostics = diagnostics;
    }

    public string Status => transport.Status;

    // The Gateway remains opt-in through the host's explicit start command.
    Task IFarmModule.OpenAsync(CancellationToken lifetime)
    {
        lock (sync) farmLifetime = lifetime;
        return Task.CompletedTask;
    }
    Task IFarmModule.CloseAsync() => Stop();

    public bool Start(bool hostReady, FoundationConfig settings) =>
        hostReady && Schedule(FoundationOperation.DiscordStart, async token =>
        {
            await transport.Start(settings, token).ConfigureAwait(false);
        });

    public bool Test(bool hostReady) => hostReady && Schedule(FoundationOperation.DiscordTest, _ => transport.Test());

    private bool Schedule(FoundationOperation stage, Func<CancellationToken, Task> action)
    {
        lock (sync)
        {
            // Do not queue sends behind a pending start or another test.
            var lifetime = farmLifetime;
            if (disposed || lifetime.IsCancellationRequested || !operation.IsCompleted) return false;
            stopping = false;
            operation = Task.Run(() => Run(stage, () => action(lifetime), lifetime));
            return true;
        }
    }

    private async Task Run(FoundationOperation stage, Func<Task> action, CancellationToken lifetime = default)
    {
        try
        {
            lifetime.ThrowIfCancellationRequested();
            await action().ConfigureAwait(false);
            if (!lifetime.IsCancellationRequested) diagnostics.Write(transport.Status);
        }
        catch (OperationCanceledException) when (lifetime.IsCancellationRequested) { diagnostics.Write("Discord operation cancelled with farm"); }
        catch (Exception ex) { diagnostics.Write("Discord error | " + diagnostics.Record(stage, ex)); }
    }

    public Task Stop()
    {
        lock (sync)
        {
            if (disposed || stopping) return operation;
            stopping = true;
            var previous = operation;
            return operation = Task.Run(async () =>
            {
                await previous.ConfigureAwait(false);
                await Run(FoundationOperation.DiscordStop, transport.Stop).ConfigureAwait(false);
            });
        }
    }

    public ValueTask DisposeAsync()
    {
        lock (sync)
        {
            if (!disposed)
            {
                disposed = true;
                var previous = operation;
                operation = Task.Run(async () =>
                {
                    await previous.ConfigureAwait(false);
                    await Run(FoundationOperation.DiscordDispose, () => transport.DisposeAsync().AsTask()).ConfigureAwait(false);
                });
            }
            return new ValueTask(operation);
        }
    }
}
