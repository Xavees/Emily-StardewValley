"""Regression tests of the Foundation runner, separate from the real game and databases."""
import contextlib
import hashlib
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import validar_foundation as runner


class RunnerChecks(unittest.TestCase):
    def test_completion_required(self):
        with self.assertRaisesRegex(runner.Failed, "missing_completion"):
            runner.count_cases(["sample PASS"] * 420, "CSharp")

    def test_missing_cases(self):
        with self.assertRaisesRegex(runner.Failed, "coverage"):
            runner.count_cases(["PASS test"] * 84 + ["unrelated output"], "Ciclo")

    def test_skipped_cases(self):
        with self.assertRaisesRegex(runner.Failed, "incomplete_unittest"):
            runner.count_cases(["Ran 54 tests in 1s", "OK (skipped=1)"], "SQLite")

    def test_changed_migration(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            script = folder / "V001_test.sql"
            script.write_bytes(b"SELECT 2;")
            with self.assertRaisesRegex(runner.Failed, "migration_mismatch"):
                runner.verify_scripts(folder, {script.name: hashlib.sha256(b"SELECT 1;").hexdigest()})

    def test_legacy_dll_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / "manifest.json").write_text(json.dumps({
                "UniqueID": "Xavees.EmilyFoundation", "Version": "2.0.0-alpha.4", "EntryDll": "Emily.Mod.dll"}))
            for lib in runner.PACKAGE_LIBS:
                if lib != "SQLitePCLRaw.provider.e_sqlite3":
                    (folder / (lib + ".dll")).write_bytes(b"fixture")
            with patch.object(runner, "verify_scripts"), self.assertRaisesRegex(runner.Failed, "missing_dependency"):
                runner.verify_package(folder)

    def test_package_fingerprint_changes(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(runner, "verify_scripts"):
            folder = Path(tmp)
            (folder / "manifest.json").write_text(json.dumps({
                "UniqueID": "Xavees.EmilyFoundation", "Version": "2.0.0-alpha.4", "EntryDll": "Emily.Mod.dll"}))
            for lib in runner.PACKAGE_LIBS:
                (folder / (lib + ".dll")).write_bytes(b"fixture")
            original = runner.verify_package(folder)
            self.assertEqual(len(original), 16)
            (folder / "Emily.Mod.dll").write_bytes(b"changed")
            self.assertNotEqual(original["Emily.Mod.dll"], runner.verify_package(folder)["Emily.Mod.dll"])

    def test_local_data_in_package(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            (folder / "manifest.json").write_text(json.dumps({
                "UniqueID": "Xavees.EmilyFoundation", "Version": "2.0.0-alpha.4", "EntryDll": "Emily.Mod.dll"}))
            for lib in runner.PACKAGE_LIBS:
                (folder / (lib + ".dll")).write_bytes(b"fixture")
            (folder / "config.json").write_text("{}")
            with patch.object(runner, "verify_scripts"), self.assertRaisesRegex(runner.Failed, "unexpected_package_content"):
                runner.verify_package(folder)

    def test_failed_build_skips_dependents_only(self):
        def fake(args, cwd=None):
            if args[0] == "dotnet":
                raise runner.Failed("exit_1")
            if args[0] == "powershell.exe":
                name = Path(args[-1]).stem.split("-")[-1]
                return ["PASS test"] * runner.PS_SUITES[name]
            count = 54 if "test_schema.SchemaTests" in args else 13
            return [f"Ran {count} tests in 1s", "OK"]

        with tempfile.TemporaryDirectory() as tmp, patch.object(runner, "command", fake), \
                patch.object(runner, "BASELINE", Path(tmp)), contextlib.redirect_stdout(io.StringIO()):
            folder = Path(tmp) / "run"
            self.assertEqual(runner.run(folder, ft09=True), 1)
            report = json.loads((folder / "report.json").read_text())
            self.assertEqual(report["status"], "FAIL")
            steps = report["steps"]
            self.assertEqual(steps["Release"]["status"], "FAIL")
            for key in ("CSharp", "Windows", "Package", "Upgrade"):
                self.assertEqual(steps[key]["status"], "SKIP")
            self.assertEqual(steps["SQLite"]["status"], "PASS")
            self.assertEqual(steps["Ciclo"]["status"], "PASS")

    def test_child_environment(self):
        with patch.dict("os.environ", {"EMILY_DISCORD_TOKEN": "test", "EMILY_DISCORD_WEBHOOK": "test"}), \
                patch.object(runner.subprocess, "run") as child:
            child.return_value.returncode = 0
            child.return_value.stdout = ""
            runner.command(["fixture"])
            self.assertFalse(any(k.upper().startswith("EMILY_") for k in child.call_args.kwargs["env"]))

    def simulate(self, ci=True, drift=False):
        calls = []

        def fake(args, cwd=None):
            calls.append(args)
            if args[:2] == ["dotnet", "build"]:
                return []
            if args[:2] == ["dotnet", "run"]:
                return ["check PASS"] * 420 + ["FOUNDATION SMOKE PASS"]
            if args[0] == "powershell.exe":
                key = Path(args[-1]).stem.split("-")[-1]
                return ["PASS check"] * runner.PS_SUITES[key]
            return ["Ran 13 tests in 1s", "OK"]

        with tempfile.TemporaryDirectory() as tmp, contextlib.redirect_stdout(io.StringIO()), \
                patch.object(runner, "command", fake), patch.object(runner, "BASELINE", Path(tmp) / "absent"), \
                patch.object(runner, "verify_package", return_value={}), \
                patch.object(runner, "verify_migrations", side_effect=runner.Failed("migration_mismatch") if drift else None):
            output = Path(tmp) / "run"
            code = runner.run(output, ci=ci)
            report = json.loads((output / "report.json").read_text())
        return code, report, calls

    def test_ci_without_game_or_archives(self):
        code, report, calls = self.simulate()
        self.assertEqual(code, 0)
        self.assertEqual(report["profile"], "ci")
        self.assertEqual(report["status"], "PASS")
        self.assertEqual(set(report["excluded"]), {"Windows", "Package", "SQLite", "Upgrade"})
        self.assertFalse(set(report["steps"]) & set(report["excluded"]))
        self.assertEqual([a[2] for a in calls if a[:2] == ["dotnet", "build"]],
                         ["tests/Emily.SmokeTests/Emily.SmokeTests.csproj"])
        self.assertEqual(report["checks"], 632)

    def test_ci_blocks_drift(self):
        code, report, calls = self.simulate(drift=True)
        self.assertEqual(code, 1)
        self.assertEqual(report["steps"]["Migrations"]["reason"], "migration_mismatch")
        self.assertEqual(report["steps"]["CSharp"]["dependencies"], ["Migrations"])
        self.assertEqual(report["steps"]["Runner"]["status"], "PASS")
        self.assertFalse(any(a[:2] == ["dotnet", "run"] for a in calls))

    def test_missing_local_baseline_fails(self):
        code, report, _ = self.simulate(ci=False)
        self.assertEqual(code, 1)
        self.assertEqual(report["steps"]["SQLite"]["reason"], "missing_database_baseline")

    def test_modes_do_not_mix(self):
        with self.assertRaisesRegex(ValueError, "conflicting_profiles"):
            runner.run(Path("unused"), ft09=True, ci=True)
