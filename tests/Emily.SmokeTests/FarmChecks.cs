using Emily.Application;

internal static class FarmChecks
{
    public static async Task Run(Action<bool,string> check)
    {
        var calls = new List<string>();
        var logs = new List<string>();
        var a = new Probe("A", calls);
        var b = new Probe("B", calls);
        bool duplicate = false;
        try { _ = new FarmLifecycle(logs.Add, a, a); }
        catch (ArgumentException) { duplicate = true; }
        check(duplicate, "Duplicate module rejected");
        var farms = new FarmLifecycle(logs.Add, a, b);
        await farms.OpenAsync(false, true);
        await farms.OpenAsync(true, false);
        check(!farms.Active && calls.Count == 0, "Require database and active host");
        await farms.OpenAsync(true, true);
        await farms.OpenAsync(true, true);
        check(farms.Active && string.Join(" ", calls) == "+A +B", "Ordered startup once per farm");
        var close = farms.CloseAsync();
        check(!farms.Active && close == farms.CloseAsync(), "Immediate revocation and idempotent close");
        await close;
        check(string.Join(" ", calls) == "+A +B -B -A", "Reverse cleanup");
        await farms.DisposeAsync();
        await farms.DisposeAsync();
        await farms.OpenAsync(true, true);
        check(!farms.Active && string.Join(" ", calls) == "+A +B -B -A xB xA", "Final disposal once and no reopening");

        calls.Clear();
        logs.Clear();
        var entered = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var slow = new Probe("slow", calls);
        slow.Open = async token =>
        {
            slow.Open = null;
            entered.SetResult(true);
            await Task.Delay(Timeout.Infinite, token);
        };
        await using (var swapping = new FarmLifecycle(logs.Add, slow, new Probe("next", calls)))
        {
            var starting = swapping.OpenAsync(true, true);
            await entered.Task.WaitAsync(TimeSpan.FromSeconds(5));
            var closing = swapping.CloseAsync();
            var reloading = swapping.OpenAsync(true, true);
            await Task.WhenAll(starting, closing, reloading).WaitAsync(TimeSpan.FromSeconds(5));
            check(swapping.Active && string.Join(" ", calls) == "+slow -slow +slow +next", "Cancel partial startup before reload");
            check(logs.Count(s => s == "Farm session active") == 1, "No stale activation");
            check(logs.Count(s => s == "Farm startup cancelled") == 1 && !logs.Contains("Farm session closed"),
                "Partial startup is cancelled rather than counted as an active closure");
        }
        check(calls.TakeLast(4).SequenceEqual(new[]{"-next","-slow","xnext","xslow"}), "Direct exit closes before disposal");

        calls.Clear();
        logs.Clear();
        var bad = new Probe("bad", calls) { Open = _ => throw new InvalidOperationException("private"), FailCleanup = true };
        await using (var isolated = new FarmLifecycle(logs.Add, bad, new Probe("good", calls)))
        {
            await isolated.OpenAsync(true, true);
            check(isolated.Active && string.Join(" ", calls) == "+bad -bad +good", "Failed module cleaned without blocking peers");
        }
        check(logs.Count(x => x.Contains("failed")) == 3 && !string.Join("", logs).Contains("private"), "Sanitized module failures");

        calls.Clear();
        var closingStarted = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var release = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var lifetimes = new List<CancellationToken>();
        var delayed = new Probe("session", calls)
        {
            Open = token => { lifetimes.Add(token); return Task.CompletedTask; },
            Close = () => { closingStarted.TrySetResult(true); return release.Task; }
        };
        await using (var repeated = new FarmLifecycle(logs.Add, delayed))
        {
            await repeated.OpenAsync(true, true);
            var firstClose = repeated.CloseAsync();
            try
            {
                await closingStarted.Task.WaitAsync(TimeSpan.FromSeconds(5));
                var secondOpen = repeated.OpenAsync(true, true);
                check(!repeated.Active && !secondOpen.IsCompleted && lifetimes[0].IsCancellationRequested,
                    "Second farm waits for first cleanup with old lifetime revoked");
                release.SetResult(true);
                await Task.WhenAll(firstClose, secondOpen).WaitAsync(TimeSpan.FromSeconds(5));
                check(repeated.Active && lifetimes.Count == 2 && lifetimes[0] != lifetimes[1] && !lifetimes[1].IsCancellationRequested,
                    "Second farm has a fresh lifetime");
                await repeated.CloseAsync();
            }
            finally { release.TrySetResult(true); }
        }
        check(lifetimes[1].IsCancellationRequested && string.Join(" ", calls) == "+session -session +session -session xsession",
            "Two farms each closed once before final disposal");
        await CheckShutdown(check);
    }

    private static async Task CheckShutdown(Action<bool,string> check)
    {
        var calls = new List<string>();
        var logs = new System.Collections.Concurrent.ConcurrentQueue<string>();
        var entered = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var release = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var delayed = new Probe("old", calls)
        {
            Close = () => { entered.TrySetResult(true); return release.Task; }
        };
        await using (var farms = new FarmLifecycle(logs.Enqueue, delayed))
        {
            await farms.OpenAsync(true, true);
            var close = farms.CloseAsync();
            try
            {
                await entered.Task.WaitAsync(TimeSpan.FromSeconds(5));
                var queued = farms.OpenAsync(true, true);
                var exit = farms.DisposeAsync().AsTask();
                check(!farms.Active && !exit.IsCompleted && !queued.IsCompleted,
                    "Game exit waits for cleanup with a queued farm");
                release.SetResult(true);
                await Task.WhenAll(close, queued, exit).WaitAsync(TimeSpan.FromSeconds(5));
                check(string.Join(" ", calls) == "+old -old xold" && logs.Count(s => s == "Farm session active") == 1,
                    "Exit discards queued farm without opening modules");
                check(logs.Count(s => s == "Farm session closed") == 1,
                    "Discarded farm must not report a second closure");
                check(logs.Count(s => s == "Farm startup cancelled") == 1,
                    "Queued farm cancellation remains observable");
            }
            finally { release.TrySetResult(true); }
        }

        calls.Clear();
        logs.Clear();
        var broken = new Probe("fault", calls)
        {
            Open = token =>
            {
                token.Register(() => throw new InvalidOperationException("private callback data"));
                return Task.CompletedTask;
            },
            FailCleanup = true
        };
        await using (var farms = new FarmLifecycle(logs.Enqueue, new Probe("healthy", calls), broken))
        {
            await farms.OpenAsync(true, true);
            var attempts = Enumerable.Range(0, 32).Select(i => Task.Run(async () =>
            {
                if (i % 2 == 0) await farms.CloseAsync();
                else await farms.DisposeAsync();
            }));
            await Task.WhenAll(attempts).WaitAsync(TimeSpan.FromSeconds(5));
            check(string.Join(" ", calls) == "+healthy +fault -fault -healthy xfault xhealthy",
                "Concurrent close and disposal release every module once despite cleanup failures");
            check(logs.Count(x => x == "Farm session closed") == 1 && logs.Count(x => x.Contains("failed")) == 3,
                "Cancellation callback failure cannot suppress final cleanup");
            check(!string.Join("", logs).Contains("private"), "Shutdown callback exception details stay private");
            await farms.OpenAsync(true, true);
            check(!farms.Active && calls.Count == 6, "Late farm events ignored after concurrent shutdown");
        }

        calls.Clear();
        logs.Clear();
        await using (var repeated = new FarmLifecycle(logs.Enqueue, new Probe("cycle", calls)))
        {
            for (int i = 0; i < 100; i++)
            {
                await repeated.OpenAsync(true, true);
                await repeated.CloseAsync();
            }
        }
        check(calls.SequenceEqual(Enumerable.Repeat(new[] { "+cycle", "-cycle" }, 100)
            .SelectMany(pair => pair).Append("xcycle")), "100 farm cycles without duplicate cleanup");
        check(logs.Count(s => s == "Farm session active") == 100 && logs.Count(s => s == "Farm session closed") == 100,
            "100 balanced lifecycle reports");
    }

    private sealed class Probe : IFarmModule
    {
        private readonly string id;
        private readonly List<string> calls;
        public Func<CancellationToken,Task>? Open;
        public Func<Task>? Close;
        public bool FailCleanup;
        public Probe(string id, List<string> calls) { this.id = id; this.calls = calls; }
        public Task OpenAsync(CancellationToken lifetime)
        {
            calls.Add("+" + id);
            return Open?.Invoke(lifetime) ?? Task.CompletedTask;
        }
        public Task CloseAsync()
        {
            calls.Add("-" + id);
            if (FailCleanup) throw new InvalidOperationException("private");
            return Close?.Invoke() ?? Task.CompletedTask;
        }
        public ValueTask DisposeAsync()
        {
            calls.Add("x" + id);
            if (FailCleanup) throw new InvalidOperationException("private");
            return ValueTask.CompletedTask;
        }
    }
}
