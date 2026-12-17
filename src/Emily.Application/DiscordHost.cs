namespace Emily.Application;

// Only the caller inspects the game's state. Network work runs outside the game loop.
public sealed class DiscordHost : IAsyncDisposable
{
    private readonly IDiscordTransport transport;
    private readonly Action<string> report;
    private readonly object sync = new();
    private Task operation = Task.CompletedTask;
    private bool stopping, disposed;

    public DiscordHost(IDiscordTransport transport, Action<string> report)
    {
        this.transport = transport;
        this.report = report;
    }

    public string Status => transport.Status;

    public bool Start(bool hostReady, FoundationConfig settings) =>
        hostReady && Schedule(() => transport.Start(settings));

    public bool Test(bool hostReady) => hostReady && Schedule(transport.Test);

    private bool Schedule(Func<Task> action)
    {
        lock (sync)
        {
            // Do not queue sends behind a pending start or another test.
            if (disposed || !operation.IsCompleted) return false;
            stopping = false;
            operation = Task.Run(() => Run(action));
            return true;
        }
    }

    private async Task Run(Func<Task> action)
    {
        try
        {
            await action().ConfigureAwait(false);
            report(transport.Status);
        }
        catch (Exception ex) { report("Discord error | " + ex.GetType().Name); }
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
                await Run(transport.Stop).ConfigureAwait(false);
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
                    await Run(() => transport.DisposeAsync().AsTask()).ConfigureAwait(false);
                });
            }
            return new ValueTask(operation);
        }
    }
}
