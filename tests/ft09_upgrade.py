"""FT09: exercise the real updater only under a fresh build/FT09-<id>."""
import hashlib
from pathlib import Path
import shutil
import sqlite3
from contextlib import closing

ROOT = Path(__file__).resolve().parents[1]


class UpgradeFailed(Exception):
    """Fixed failure codes for the local report."""


def inventory(folder):
    return {p.relative_to(folder): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in folder.rglob("*") if p.is_file()}


def fixture(data, migrations):
    data.mkdir()
    (data / "config.json").write_text('{"version":1,"communicationMode":"disabled","locale":"pt-BR","panelRefreshSeconds":60}', encoding="ascii")
    stamp = "2026-01-01T00:00:00Z"
    with closing(sqlite3.connect(data / "emily.db")) as db:
        db.execute("PRAGMA foreign_keys=ON")
        for i, file in enumerate(sorted(migrations.glob("*.sql")), 1):
            db.executescript(file.read_text(encoding="utf-8-sig"))
            db.execute("INSERT INTO schema_migrations VALUES(?,?,?,?,0)",
                       (i, file.stem, hashlib.sha256(file.read_bytes()).hexdigest(), stamp))
        db.execute("INSERT INTO farms VALUES(1,'9001','FT09','shared',?,?,NULL)", (stamp, stamp))
        db.commit()


def rehearse(output, command, verify_package):
    run_id = output.name.removeprefix("FT09-")
    if (output.parent != ROOT / "build" or len(run_id) != 32 or
            output.name != "FT09-" + run_id or any(c not in "0123456789abcdef" for c in run_id)
            or output.resolve() != output):
        raise UpgradeFailed("invalid_fixture_root")
    game = output / "game"
    package = output / "package"
    old = ROOT / "build/FT04-check"
    if not old.is_dir() or (old / "foundation-data").exists():
        raise UpgradeFailed("missing_clean_ft04")
    dest = game / "Mods/EmilyFoundation"
    # Copy only distribution files, never a prior database or configuration.
    dest.mkdir(parents=True)
    for file in old.iterdir():
        if file.name == "manifest.json" or file.name.endswith((".dll", ".pdb", ".deps.json")):
            shutil.copyfile(file, dest / file.name)
    (dest / "migrations").mkdir()
    for file in (old / "migrations").glob("V*.sql"):
        shutil.copyfile(file, dest / "migrations" / file.name)
    data = dest / "foundation-data"
    fixture(data, dest / "migrations")
    other = game / "Mods/OtherFixture"
    other.mkdir()
    (other / "marker").write_bytes(b"unchanged")
    before = inventory(dest)
    neighbor = inventory(other)
    expected = inventory(package) | {Path("foundation-data") / p: h for p, h in inventory(data).items()}
    checks = 0

    def check(ok, code):
        nonlocal checks
        if not ok:
            raise UpgradeFailed(code)
        checks += 1

    def invoke(reason="", fault=False):
        # A process-local debugger action corrupts only the synthetic replacement,
        # after the directory swap. No fault switch exists in the updater.
        script = "$ErrorActionPreference='Stop'; $u=(Resolve-Path ./Update-Foundation.ps1).Path;"
        if fault:
            script += r"""
$line = Select-String -LiteralPath $u -SimpleMatch 'Assert-EmilyMatch $expected @(Get-EmilyInventory $dest)'
if (@($line).Count -ne 1) { throw 'missing fault point' }
$global:fixtureFile = Join-Path $PWD 'build/FT09-ID/game/Mods/EmilyFoundation/Emily.Mod.dll'
$null = Set-PSBreakpoint -Script $u -Line $line.LineNumber -Action {
    [IO.File]::WriteAllText($global:fixtureFile,'injected')
}
""".replace("FT09-ID", output.name)
        call = "& $u -RehearsalId " + run_id
        if reason:
            call = ("try { " + call + "; throw 'unexpected success' } catch { "
                    "if ($_.Exception.Message -notlike '" + reason + "*') { throw }; 'blocked' }")
        lines = command(["powershell.exe", "-NonInteractive", "-NoProfile", "-ExecutionPolicy",
                         "Bypass", "-Command", script + call])
        if reason:
            check(lines[-1:] == ["blocked"] and inventory(dest) == before, "unsafe_rejection")

    wal = data / "emily.db-wal"
    wal.write_bytes(b"fixture")
    before[wal.relative_to(dest)] = hashlib.sha256(wal.read_bytes()).hexdigest()
    invoke("SQLite sidecar")
    wal.unlink()
    del before[wal.relative_to(dest)]
    extra = package / "unexpected.db"
    with extra.open("xb") as stream:
        stream.write(b"fixture")
    try:
        invoke("Package contains")
    finally:
        extra.unlink()
    check(not list(game.glob("Emily-update-*")), "premature_swap")
    invoke("Inventory or SHA256 mismatch", fault=True)
    failed = list(game.glob("Emily-update-*/failed/Emily.Mod.dll"))
    check(len(failed) == 1 and failed[0].read_bytes() == b"injected", "missing_quarantine")
    invoke()
    copies = list(game.glob("Emily-update-*/previous"))
    check(len(copies) == 1 and inventory(copies[0]) == before, "backup_mismatch")
    check(inventory(dest) == expected, "installed_mismatch")
    check(inventory(other) == neighbor, "neighbor_changed")
    with closing(sqlite3.connect((data / "emily.db").as_uri() + "?mode=ro", uri=True)) as db:
        check(db.execute("PRAGMA integrity_check").fetchall() == [("ok",)], "integrity")
        check(not db.execute("PRAGMA foreign_key_check").fetchall(), "foreign_keys")
        check(db.execute("SELECT game_save_id,name FROM farms").fetchall() == [("9001", "FT09")],
              "lost_farm")
        check(db.execute("SELECT count(*) FROM schema_migrations").fetchone() == (11,), "ledger")
    verify_package(package)
    return checks
