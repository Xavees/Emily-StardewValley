namespace Emily.Application;

// Callbacks run off the game thread. Modules must not retain SMAPI or game objects.
public interface IFarmModule : IAsyncDisposable
{
    Task OpenAsync(CancellationToken lifetime);
    // Also called after partial startup. Must release all session state.
    Task CloseAsync();
}

public sealed class FarmLifecycle : IAsyncDisposable
{
    private readonly IFarmModule[] modules;
    private readonly FoundationDiagnostics diagnostics;
    private readonly object sync = new();
    private Task transition = Task.CompletedTask;
    private sealed class Session : IDisposable
    {
        public readonly CancellationTokenSource Lifetime = new();
        public readonly Stack<IFarmModule> Started = new();
        public void Dispose() => Lifetime.Dispose();
    }
    private Session? current;
    private bool disposed;
    private volatile bool active;
    public bool Active => active;

    public FarmLifecycle(Action<string> report, params IFarmModule[] modules)
        : this(new FoundationDiagnostics(report), modules) { }

    public FarmLifecycle(FoundationDiagnostics diagnostics, params IFarmModule[] modules)
    {
        if (modules.Any(x => x == null) || modules.Distinct(ReferenceEqualityComparer.Instance).Count() != modules.Length)
            throw new ArgumentException("Invalid or duplicate module", nameof(modules));
        this.modules = modules.ToArray();
        this.diagnostics = diagnostics;
    }

    // A new farm waits for cleanup even if the player reloads immediately.
    public Task OpenAsync(bool databaseReady, bool hostReady)
    {
        lock (sync)
        {
            if (disposed || current != null || !databaseReady || !hostReady) return transition;
            var session = current = new Session();
            var previous = transition;
            return transition = Task.Run(async () =>
            {
                await previous.ConfigureAwait(false);
                foreach (var module in modules)
                {
                    lock (sync) { if (current != session) return; }
                    session.Started.Push(module);
                    try { await module.OpenAsync(session.Lifetime.Token).ConfigureAwait(false); }
                    catch (OperationCanceledException) when (session.Lifetime.IsCancellationRequested) { return; }
                    catch (Exception ex)
                    {
                        Failure(module, FoundationOperation.ModuleOpen, ex);
                        await CloseModule(session.Started.Pop()).ConfigureAwait(false);
                    }
                }
                lock (sync)
                {
                    if (current != session) return;
                    active = true;
                }
                diagnostics.Write("Farm session active");
            });
        }
    }

    public Task CloseAsync()
    {
        lock (sync) return CloseLocked();
    }

    private Task CloseLocked()
    {
        var session = current;
        if (session == null) return transition;
        // A queued or partially opened farm still needs cleanup, but never became active.
        var wasActive = active;
        current = null;
        active = false;
        var previous = transition;
        return transition = Task.Run(async () =>
        {
            using (session)
            {
                try { session.Lifetime.Cancel(); }
                catch (AggregateException ex)
                {
                    diagnostics.Record(FoundationOperation.SessionCancel, ex);
                    diagnostics.Write("Farm cancellation callback failed");
                }
                await previous.ConfigureAwait(false);
                while (session.Started.TryPop(out var module)) await CloseModule(module).ConfigureAwait(false);
                diagnostics.Write(wasActive ? "Farm session closed" : "Farm startup cancelled");
            }
        });
    }

    public ValueTask DisposeAsync()
    {
        lock (sync)
        {
            if (disposed) return new ValueTask(transition);
            disposed = true;
            var previous = CloseLocked();
            transition = Task.Run(async () =>
            {
                await previous.ConfigureAwait(false);
                foreach (var module in modules.Reverse())
                {
                    try { await module.DisposeAsync().ConfigureAwait(false); }
                    catch (Exception ex) { Failure(module, FoundationOperation.ModuleDispose, ex); }
                }
            });
            return new ValueTask(transition);
        }
    }

    private async Task CloseModule(IFarmModule module)
    {
        try { await module.CloseAsync().ConfigureAwait(false); }
        catch (Exception ex) { Failure(module, FoundationOperation.ModuleClose, ex); }
    }

    private void Failure(IFarmModule module, FoundationOperation stage, Exception ex)
    {
        var action = stage switch
        {
            FoundationOperation.ModuleOpen => "open",
            FoundationOperation.ModuleClose => "close",
            _ => "dispose"
        };
        diagnostics.Write($"Farm module {module.GetType().Name} {action} failed | {diagnostics.Record(stage, ex)}");
    }
}
