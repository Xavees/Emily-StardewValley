"""Foundation: local and CI regression suites. No installation or live Discord calls."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
import time
import uuid

from ft09_upgrade import UpgradeFailed, rehearse

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "docs/database-baseline"
SQL_CLASSES = ("test_advanced.AdvancedTests", "test_audit.AuditTests",
               "test_migrations.MigrationTests", "test_schema.SchemaTests")
PACKAGE_LIBS = ("Emily.Mod", "Emily.Application", "Emily.Infrastructure", "Emily.Domain",
                "Dapper", "Microsoft.Data.Sqlite", "DSharpPlus", "e_sqlite3",
                "Microsoft.Bcl.AsyncInterfaces", "Microsoft.Extensions.Logging.Abstractions",
                "Newtonsoft.Json", "SQLitePCLRaw.batteries_v2", "SQLitePCLRaw.core",
                "SQLitePCLRaw.provider.e_sqlite3", "System.Collections.Immutable")
PS_SUITES = {"Ciclo": 155, "Compatibilidade": 8, "Reconexao": 36}


class Failed(Exception):
    """Only fixed error codes belong in the on-disk report."""


def command(args, cwd=ROOT):
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith("EMILY_")}
    result = subprocess.run(args, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            timeout=240, encoding="utf-8", errors="replace")
    if result.returncode:
        # Keep raw output out of the report (paths, test payloads or credentials).
        print(result.stdout[-2000:], file=sys.stderr)
        raise Failed(f"exit_{result.returncode}")
    return result.stdout.splitlines()


def count_cases(lines, suite):
    if suite == "CSharp":
        if not lines or lines[-1] != "FOUNDATION SMOKE PASS":
            raise Failed("missing_completion")
        count = sum(line.endswith(" PASS") for line in lines[:-1])
        minimum = 253
    elif suite in ("SQLite", "Runner"):
        ran = [int(m[1]) for line in lines if (m := re.match(r"Ran (\d+) tests? in ", line))]
        if len(ran) != 1 or "OK" not in lines or any(line.startswith("OK (") for line in lines):
            raise Failed("incomplete_unittest")
        count, minimum = ran[0], (54 if suite == "SQLite" else 13)
    else:
        count = sum(line.startswith("PASS ") for line in lines)
        minimum = PS_SUITES[suite]
    if count < minimum:
        raise Failed(f"coverage_{count}_below_{minimum}")
    return count


def verify_scripts(folder, expected):
    actual = {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in folder.glob("*.sql")}
    if actual != expected:
        raise Failed("migration_mismatch")


def verify_migrations():
    expected = {}
    for entry in (ROOT / "database/checksums.sha256").read_text(encoding="utf-8").splitlines():
        digest, name = entry.split()
        expected[name] = digest
    if len(expected) != 11:
        raise Failed("invalid_inventory")
    verify_scripts(ROOT / "database/migrations", expected)
    return expected


def verify_package(package):
    verify_scripts(package / "migrations", verify_migrations())
    manifest = json.loads((package / "manifest.json").read_text(encoding="utf-8-sig"))
    if (manifest.get("UniqueID"), manifest.get("Version"), manifest.get("EntryDll")) != (
            "Xavees.EmilyFoundation", "2.0.0-alpha.4", "Emily.Mod.dll"):
        raise Failed("manifest_mismatch")
    for name in PACKAGE_LIBS:
        dll = package / (name + ".dll")
        if not dll.is_file() or not dll.stat().st_size:
            raise Failed("missing_dependency")
    if any(p.name.lower() in ("config.json", "foundation-data", "stardew valley.dll",
                             "stardewmoddingapi.dll") or p.name.lower().endswith((".db", ".db-wal", ".db-shm"))
           for p in package.rglob("*")):
        raise Failed("unexpected_package_content")
    files = [package / "manifest.json", *(package / (lib + ".dll") for lib in PACKAGE_LIBS)]
    return {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in files}


def run(output, ft09=False, *, ci=False):
    if ci and ft09:
        raise ValueError("conflicting_profiles")
    profile = "ci" if ci else "ft09" if ft09 else "ft08"
    excluded = ["Windows", "Package", "SQLite", "Upgrade"] if ci else ([] if ft09 else ["Upgrade"])
    output.mkdir(parents=True, exist_ok=False)
    package = output / "package"
    report = output / "report.json"
    steps = {}

    def step(name, action, requires=()):
        start = time.monotonic()
        result = {"status": "PASS", "checks": 0}
        missing = [key for key in requires if steps[key]["status"] != "PASS"]
        if missing:
            result.update(status="SKIP", dependencies=missing)
        else:
            try:
                value = action()
                if name == "Package":
                    result["sha256"] = value
                if isinstance(value, int):
                    result["checks"] = value
            except (Failed, UpgradeFailed, sqlite3.Error, OSError, subprocess.TimeoutExpired, ValueError) as exc:
                result.update(status="FAIL", reason=str(exc) if isinstance(exc, (Failed, UpgradeFailed)) else type(exc).__name__)
        result["seconds"] = round(time.monotonic() - start, 3)
        steps[name] = result
        print(name, result["status"], result.get("reason", result["checks"] or ""), flush=True)
        save("RUNNING")

    def save(status):
        data = {"run": output.name, "profile": profile, "excluded": excluded,
                "status": status, "checks": sum(s["checks"] for s in steps.values()), "steps": steps}
        temp = report.with_suffix(".tmp")
        temp.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
        temp.replace(report)

    save("RUNNING")
    if ci:
        step("Migrations", verify_migrations)
        step("CoreRelease", lambda: command(["dotnet", "build", "tests/Emily.SmokeTests/Emily.SmokeTests.csproj",
             "-c", "Release", "-m:1", "-v:q"]))
    else:
        step("Release", lambda: command(["dotnet", "build", "Emily.sln", "-c", "Release", "-m:1", "-v:q"]))
        step("Windows", lambda: command(["dotnet", "build", "src/Emily.Mod/Emily.Mod.csproj",
             "-c", "Release", "-r", "win-x64", "--self-contained", "false", "-o", str(package), "-m:1", "-v:q"]),
             ("Release",))
        step("Package", lambda: verify_package(package), ("Windows",))
    step("CSharp", lambda: count_cases(command(["dotnet", "run", "--project", "tests/Emily.SmokeTests",
         "-c", "Release", "--no-build"]), "CSharp"), ("CoreRelease", "Migrations") if ci else ("Release",))
    for suite in PS_SUITES:
        step(suite, lambda s=suite: count_cases(command(["powershell.exe", "-NoProfile",
             "-ExecutionPolicy", "Bypass", "-File", f"tests/Testar-{s}.ps1"]), s))
    def historical_sqlite():
        if not BASELINE.is_dir():
            raise Failed("missing_database_baseline")
        return count_cases(command([sys.executable, "-B", "-m", "unittest", "-q",
         *SQL_CLASSES], cwd=BASELINE), "SQLite")

    if not ci:
        step("SQLite", historical_sqlite)
    step("Runner", lambda: count_cases(command([sys.executable, "-B", "-m", "unittest", "-q",
         "test_validar_foundation.RunnerChecks"], cwd=ROOT / "tests"), "Runner"))
    if ft09:
        step("Upgrade", lambda: rehearse(output, command, verify_package), ("Package",))
    ok = all(s["status"] == "PASS" for s in steps.values())
    save("PASS" if ok else "FAIL")
    print(report, flush=True)
    return 0 if ok else 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--ci", action="store_true", help="Windows checks without game or local archives")
    modes.add_argument("--ft09", action="store_true", help="Full local run with isolated upgrade")
    args = parser.parse_args()
    prefix = "FT11-" if args.ci else "FT09-" if args.ft09 else "FT08-"
    sys.exit(run(ROOT / "build" / (prefix + uuid.uuid4().hex), args.ft09, ci=args.ci))
