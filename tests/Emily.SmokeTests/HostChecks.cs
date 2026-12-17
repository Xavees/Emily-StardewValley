using Emily.Application;

internal static class HostChecks
{
    public static async Task Run(Action<bool,string> check)
    {
        var fake = new FakeTransport();
        var reports = new List<string>();
        var host = new DiscordHost(fake, reports.Add);
        var settings = new FoundationConfig { CommunicationMode = "webhook" };
        check(!host.Start(false, settings) && !host.Test(false), "Reject non-host and unavailable world");
        check(host.Start(true, settings), "Host schedules connection");
        await fake.Started.Task.WaitAsync(TimeSpan.FromSeconds(5));
        check(!host.Test(true) && !host.Start(true, settings), "No queued sends or duplicate startup");
        var stop = host.Stop();
        check(stop == host.Stop() && !stop.IsCompleted && !host.Test(true), "Stop pending during connection");
        fake.Release.SetResult(true);
        await stop.WaitAsync(TimeSpan.FromSeconds(5));
        check(fake.Calls == "start stop ", "Title return stops after startup without sending");
        check(host.Start(true, settings), "Restart accepted after stop");
        await host.Stop();
        check(fake.Calls == "start stop start stop ", "Repeated host lifecycle");
        check(host.Test(true), "Dispatch explicit diagnostic");
        await host.DisposeAsync();
        await host.DisposeAsync();
        check(reports.Contains("Discord error | InvalidOperationException") &&
            !string.Join("",reports).Contains("dummy"), "Failure isolated without exception text");
        check(fake.Calls.EndsWith("test dispose ") && !host.Start(true,settings) && !host.Test(true),
            "Dispose once and reject late commands");
    }

    private sealed class FakeTransport : IDiscordTransport
    {
        public readonly TaskCompletionSource<bool> Started = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public readonly TaskCompletionSource<bool> Release = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public string Calls = "";
        public string Status => "fake";
        public Task Start(FoundationConfig settings)
        {
            Calls += "start ";
            Started.TrySetResult(true);
            return Release.Task;
        }
        public Task Stop() { Calls += "stop "; return Task.CompletedTask; }
        public Task Test() { Calls += "test "; throw new InvalidOperationException("dummy"); }
        public ValueTask DisposeAsync() { Calls += "dispose "; return ValueTask.CompletedTask; }
    }
}
