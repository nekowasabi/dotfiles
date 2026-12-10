#!/usr/bin/env python3
"""わざと壊した設定と README を unattended_check が見つけることを確かめる。"""

import copy
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import unattended_check as uc

SETTINGS = json.loads((uc.HERE / "settings.unattended.json").read_text(encoding="utf-8"))
POLICY = json.loads((uc.HERE / "unattended_policy.json").read_text(encoding="utf-8"))
README = (uc.HERE / "README.md").read_text(encoding="utf-8")


class UnattendedCheckTest(unittest.TestCase):
    def errors(self, mutate):
        settings = copy.deepcopy(SETTINGS)
        mutate(settings["permissions"])
        return uc.settings_errors(settings, POLICY)

    def test_current_files_pass(self) -> None:
        self.assertEqual(uc.settings_errors(SETTINGS, POLICY), [])
        self.assertEqual(uc.readme_errors(README, SETTINGS, POLICY), [])

    def test_removing_any_deny_fails(self) -> None:
        for rule in SETTINGS["permissions"]["deny"]:
            with self.subTest(rule):
                self.assertTrue(self.errors(lambda p: p["deny"].remove(rule)))

    def test_adding_forbidden_allow_fails(self) -> None:
        rules = [
            "Bash", "Bash(*)", "Bash(r*)", "Bash(rm:*)", "Bash(rm -rf a)", "Bash(git:*)",
            "Bash(git branch:*)", "Bash(git push:*)", "Bash(gh pr:*)", "Bash(curl:*)",
            "Bash(kb:*)", "Bash(kb index:*)", "Bash(kb sync)", "Bash(kb ingest:*)",
            "Bash(kb promote:*)", "Bash(kb distill:*)", "Bash(kb dream:*)",
            "Edit", "Write", "WebFetch", "Read(~/.env*)",
        ]
        for rule in rules:
            with self.subTest(rule):
                self.assertTrue(self.errors(lambda p: p["allow"].append(rule)))

    def test_removing_kb_allow_fails(self) -> None:
        for rule in ("Bash(kb capture:*)", "Bash(kb index)"):
            with self.subTest(rule):
                self.assertTrue(self.errors(lambda p: p["allow"].remove(rule)))

    def test_bad_structure_fails(self) -> None:
        self.assertTrue(uc.settings_errors({}, POLICY))
        self.assertTrue(uc.settings_errors({**SETTINGS, "hooks": {}}, POLICY))
        self.assertTrue(self.errors(lambda p: p.pop("deny")))
        self.assertTrue(self.errors(lambda p: p["deny"].append(1)))

    def test_readme_drift_fails(self) -> None:
        for old, new in [
            ("| `index` | 入れた |", "| `index` | 入れない |"),
            ("| `sync` | 入れない |", "| `sync` | 入れた |"),
            ("| `rm` | 3 | 入れない |", "| `rm` | 3 | 入れた |"),
        ]:
            with self.subTest(old):
                self.assertIn(old, README)
                self.assertTrue(uc.readme_errors(README.replace(old, new), SETTINGS, POLICY))

    def test_exit_code(self) -> None:
        script = str(uc.HERE / "unattended_check.py")
        broken = copy.deepcopy(SETTINGS)
        broken["permissions"]["deny"] = []
        with tempfile.TemporaryDirectory() as tmp:
            for text, code in [(json.dumps(SETTINGS), 0), (json.dumps(broken), 1), ("{", 1)]:
                path = Path(tmp) / "settings.json"
                path.write_text(text, encoding="utf-8")
                run = subprocess.run([sys.executable, script, str(path)], stdout=subprocess.PIPE)
                self.assertEqual(run.returncode, code, run.stdout)


if __name__ == "__main__":
    unittest.main()
