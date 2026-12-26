using Emily.Application;

internal static class HostChecks
{
    public static async Task Run(Action<bool,string> check)
    {
        var diagnostic = new FakeTransport();
        var lifecycleReports = new System.Collections.Concurrent.ConcurrentQueue<string>();
        var discord = new DiscordHost(diagnostic, lifecycleReports.Enqueue);
        await using (var lifecycle = new FarmLifecycle(lifecycleReports.Enqueue, discord))
        {
            await lifecycle.OpenAsync(true, true);
            check(diagnostic.Calls == "", "Farm load never auto-connects Discord");
            check(discord.Start(lifecycle.Active, new FoundationConfig { CommunicationMode = "webhook" }), "Active lifecycle permits explicit start");
            await diagnostic.Started.Task.WaitAsync(TimeSpan.FromSeconds(5));
            var leaving = lifecycle.CloseAsync();
            check(!discord.Test(lifecycle.Active), "Title blocks diagnostic dispatch immediately");
            diagnostic.Release.SetResult(true);
            await leaving.WaitAsync(TimeSpan.FromSeconds(5));
            check(diagnostic.Calls == "start stop ", "Farm lifecycle drains pending Gateway startup");
        }
        check(diagnostic.Calls == "start stop dispose ", "Discord released once after title");
        await CheckDelayedGateway(check);
        var shutdownEvents = new System.Collections.Concurrent.ConcurrentQueue<string>();
        var diagnostics = new FoundationDiagnostics(shutdownEvents.Enqueue);
        var broken = new FakeTransport { FailCleanup = true };
        var failingHost = new DiscordHost(broken, diagnostics);
        await using (var farms = new FarmLifecycle(diagnostics, failingHost))
        {
            await farms.OpenAsync(true, true);
            await farms.CloseAsync().WaitAsync(TimeSpan.FromSeconds(5));
            check(!farms.Active && diagnostics.Last == new FailureSnapshot(1, FoundationOperation.DiscordStop, "IOException", null),
                "Stop failure recorded once without blocking title");
            await Task.WhenAll(farms.DisposeAsync().AsTask(), farms.DisposeAsync().AsTask()).WaitAsync(TimeSpan.FromSeconds(5));
            check(diagnostics.Last == new FailureSnapshot(2, FoundationOperation.DiscordDispose, "InvalidOperationException", null),
                "Disposal failure classified separately after stop failure");
        }
        check(broken.Calls == "stop dispose " && !failingHost.Test(true), "Failed cleanup never retried or reopened by late commands");
        check(!string.Join("", shutdownEvents).Contains("private-test-data") && !diagnostics.Status.Contains("private-test-data"),
            "Shutdown failures do not expose exception messages");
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

    private static async Task CheckDelayedGateway(Action<bool,string> check)
    {
        var fake = new FakeTransport();
        var reports = new System.Collections.Concurrent.ConcurrentQueue<string>();
        var discord = new DiscordHost(fake, reports.Enqueue);
        var settings = new FoundationConfig { CommunicationMode = "gateway", DiscordGuildId = "123", DiscordChannelId = "456" };
        var cooperative = new FakeTransport { Cancellable = true };
        var cancellableHost = new DiscordHost(cooperative, reports.Enqueue);
        await using (var active = new FarmLifecycle(reports.Enqueue, cancellableHost))
        {
            await active.OpenAsync(true, true);
            try
            {
                check(cancellableHost.Start(active.Active, settings), "Start cancellable transport");
                await cooperative.Started.Task.WaitAsync(TimeSpan.FromSeconds(5));
                await active.CloseAsync().WaitAsync(TimeSpan.FromSeconds(2));
                check(!cooperative.Release.Task.IsCompleted && cooperative.Calls == "start stop ",
                    "Title cancels cooperative startup without manual release");
                check(reports.Contains("Discord operation cancelled with farm") && !cancellableHost.Start(true, settings),
                    "Cancelled farm rejects stale start even with outdated host flag");
                await active.OpenAsync(true, true);
                cooperative.Release.SetResult(true);
                check(cancellableHost.Start(active.Active, settings), "Fresh farm replaces cancelled lifetime");
                await active.CloseAsync();
            }
            finally { cooperative.Release.TrySetResult(true); }
        }
        await using var farms = new FarmLifecycle(reports.Enqueue, discord);
        await farms.OpenAsync(true, true);
        try
        {
            check(discord.Start(farms.Active, settings), "Delayed Gateway explicitly started");
            await fake.Started.Task.WaitAsync(TimeSpan.FromSeconds(5));
            var closing = farms.CloseAsync();
            var second = farms.OpenAsync(true, true);
            check(!farms.Active && !second.IsCompleted && !discord.Start(farms.Active, settings),
                "No second Gateway while first startup is pending");
            fake.Release.SetResult(true);
            await Task.WhenAll(closing, second).WaitAsync(TimeSpan.FromSeconds(5));
            check(farms.Active && fake.Calls == "start stop ", "Next farm does not inherit the Gateway");
            check(discord.Start(farms.Active, settings), "Fresh explicit start on second farm");
            await fake.SecondStarted.Task.WaitAsync(TimeSpan.FromSeconds(5));
            await farms.CloseAsync().WaitAsync(TimeSpan.FromSeconds(5));
            check(fake.Calls == "start stop start stop ", "Each active farm stops its own Gateway");
        }
        finally { fake.Release.TrySetResult(true); }

        var stalled = new FakeTransport();
        var host = new DiscordHost(stalled, reports.Enqueue);
        await using var pending = new FarmLifecycle(reports.Enqueue, host);
        await pending.OpenAsync(true, true);
        try
        {
            check(host.Start(pending.Active, settings), "Simulated slow connection before game exit");
            await stalled.Started.Task.WaitAsync(TimeSpan.FromSeconds(5));
            var disposal = pending.DisposeAsync().AsTask();
            var timedOut = false;
            try { await disposal.WaitAsync(TimeSpan.FromSeconds(2)); }
            catch (TimeoutException) { timedOut = true; }
            check(timedOut && !pending.Active && !host.Test(pending.Active) && stalled.Calls == "start ",
                "Pending disposal beyond SMAPI wait budget blocks new commands");
            stalled.Release.SetResult(true);
            await disposal.WaitAsync(TimeSpan.FromSeconds(5));
            check(stalled.Calls == "start stop dispose ", "Late connection drained exactly once if process remains alive");
        }
        finally { stalled.Release.TrySetResult(true); }
    }

    private sealed class FakeTransport : IDiscordTransport
    {
        public readonly TaskCompletionSource<bool> Started = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public readonly TaskCompletionSource<bool> SecondStarted = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public readonly TaskCompletionSource<bool> Release = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public string Calls = "";
        public bool Cancellable, FailCleanup;
        public string Status => "fake";
        public Task Start(FoundationConfig settings, CancellationToken lifetime = default)
        {
            Calls += "start ";
            if (!Started.TrySetResult(true)) SecondStarted.TrySetResult(true);
            return Cancellable ? Release.Task.WaitAsync(lifetime) : Release.Task;
        }
        public Task Stop()
        {
            Calls += "stop ";
            return FailCleanup ? Task.FromException(new IOException("private-test-data")) : Task.CompletedTask;
        }
        public Task Test() { Calls += "test "; throw new InvalidOperationException("dummy"); }
        public ValueTask DisposeAsync()
        {
            Calls += "dispose ";
            if (FailCleanup) throw new InvalidOperationException("private-test-data");
            return ValueTask.CompletedTask;
        }
    }
}
