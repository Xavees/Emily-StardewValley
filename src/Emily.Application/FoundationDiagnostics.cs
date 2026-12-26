namespace Emily.Application;

public enum FoundationOperation
{
    Configuration, Database, DiscordStart, DiscordTest, DiscordStop, DiscordDispose,
    Registration, Slash, Button, Disconnect, ModuleOpen, ModuleClose, ModuleDispose,
    SessionCancel, Shutdown, LogOutput, Fallback
}

public sealed record FailureSnapshot(long Count, FoundationOperation Operation, string ExceptionType, int? HttpStatus);

// Keep only the latest summary per host. Never retain exception objects, URLs or payloads.
public sealed class FoundationDiagnostics
{
    private readonly Action<string> output;
    private readonly object sync = new();
    private FailureSnapshot? last;

    public FoundationDiagnostics(Action<string> output) => this.output = output;
    public FailureSnapshot? Last { get { lock (sync) return last; } }

    public string Status
    {
        get
        {
            var snapshot = Last;
            if (snapshot == null) return "EMILY DIAGNOSTICS | failures=0";
            return $"EMILY DIAGNOSTICS | failures={snapshot.Count} | last={snapshot.Operation} | type={snapshot.ExceptionType}" +
                (snapshot.HttpStatus is int code ? $" | http={code}" : "");
        }
    }

    public string Record(FoundationOperation operation, Exception error, int? httpStatus = null)
    {
        var cause = error is AggregateException aggregate ? aggregate.GetBaseException() : error;
        var type = cause.GetType().Name;
        if (cause is HttpRequestException { StatusCode: { } status }) httpStatus = (int)status;
        if (httpStatus is < 100 or > 599) httpStatus = null;
        lock (sync) last = new((last?.Count ?? 0) + 1, operation, type, httpStatus);
        return type;
    }

    // Only for preformatted internal events. A broken output must not interrupt farm cleanup.
    public void Write(string message)
    {
        try { output(message); }
        catch (Exception ex) { Record(FoundationOperation.LogOutput, ex); }
    }
}
