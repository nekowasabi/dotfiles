#!/usr/bin/env python3
"""settings.unattended.json と README の表を unattended_policy.json と照合する。

使い方: unattended_check.py [設定ファイル]
違反を 1 行ずつ出し、1 件でもあれば終了コード 1 を返す。
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
RULE = re.compile(r"(\w+)(?:\((.+)\))?")
# find actions that a prefix rule cannot approve, per the official permissions docs
FIND_ACTIONS = re.compile(r" -(exec|execdir|ok|okdir|delete|rm|fprint0?|fprintf|fls|files0-from)\b")


def bash_specs(rules):
    return [r[len("Bash("):-1] for r in rules if r.startswith("Bash(")]


def matches(spec, command):
    # shortcut: approximates the documented matching of one simple command;
    # compound commands and wrappers are out of scope, use the real CLI for those
    if spec.endswith(":*"):
        spec = spec[:-2] + " *"
    if spec.endswith(" *") and spec.count("*") == 1 and command == spec[:-2]:
        return True
    pattern = ".*".join(re.escape(part) for part in spec.split("*"))
    return re.fullmatch(pattern, command, re.DOTALL) is not None


def decide(command, permissions):
    """deny / allow / none (どの規則にも当たらない) を返す。"""
    if any(matches(s, command) for s in bash_specs(permissions["deny"])):
        return "deny"
    if command.startswith("find ") and FIND_ACTIONS.search(command):
        return "none"
    if any(matches(s, command) for s in bash_specs(permissions["allow"])):
        return "allow"
    return "none"


def structure_errors(settings):
    if not isinstance(settings, dict) or set(settings) - {"$schema"} != {"permissions"}:
        return ["最上位のキーは $schema と permissions だけにする"]
    permissions = settings["permissions"]
    if not isinstance(permissions, dict) or set(permissions) != {"allow", "deny"}:
        return ["permissions のキーは allow と deny だけにする"]
    errors = []
    for name, rules in permissions.items():
        if not isinstance(rules, list) or not all(
            isinstance(r, str) and RULE.fullmatch(r) for r in rules
        ):
            errors.append(f"{name} は Tool か Tool(...) の文字列の配列にする")
        elif len(rules) != len(set(rules)):
            errors.append(f"{name} に重複がある")
    return errors


def allow_errors(allow, policy):
    errors = []
    kb_rules = {r for rules in policy["kb"].values() for r in rules}
    for rule in allow:
        tool, spec = RULE.fullmatch(rule).groups()
        if tool != "Bash":
            if rule not in policy["allowed_tools"]:
                errors.append(f"allow に入れられないツール: {rule}")
            continue
        prefix = spec is not None and spec.endswith(":*")
        text = (spec[:-2] if prefix else spec) if spec else "*"
        if "*" in text:
            errors.append(f"allow の * は末尾の :* だけにする: {rule}")
            continue
        words = text.split()
        if words[0] == "kb":
            if spec not in kb_rules:
                errors.append(f"kb の表に無い許可: {rule}")
            continue
        for command in policy["forbidden_commands"]:
            banned = command.split()
            if words[: len(banned)] == banned or (
                prefix and banned[: len(words)] == words
            ):
                errors.append(f"禁止コマンド {command} を許可している: {rule}")
    missing = kb_rules - set(bash_specs(allow))
    return errors + [f"kb の表にあるのに allow に無い: Bash({r})" for r in sorted(missing)]


def settings_errors(settings, policy):
    errors = structure_errors(settings)
    if errors:
        return errors
    permissions = settings["permissions"]
    allow, deny = permissions["allow"], permissions["deny"]
    errors = allow_errors(allow, policy)
    errors += [f"allow と deny の両方にある: {r}" for r in allow if r in deny]
    errors += [f"必須の deny が無い: {r}" for r in policy["required_deny"] if r not in deny]
    for expected, commands in policy["cases"].items():
        for command in commands:
            actual = decide(command, permissions)
            if actual != expected:
                errors.append(f"判定が違う: {command} は {expected} のはずが {actual}")
    return errors


def table(text):
    """README の表から {名前: 許可の列} を作る。"""
    rows = {}
    for line in text.splitlines():
        cells = [c.strip() for c in line.strip("|").split("|")]
        verdict = next((c for c in cells if c in ("入れた", "入れない", "一部")), None)
        if verdict:
            for name in re.findall(r"`([^`]+)`", cells[0]):
                rows[name] = verdict
    return rows


def readme_errors(readme, settings, policy):
    commands_part, found, kb_part = readme.partition("### `kb` のサブコマンド")
    if not found:
        return ["README に kb の表が無い"]
    heads = {s.split()[0].split(":")[0] for s in bash_specs(settings["permissions"]["allow"])}
    commands, kb = table(commands_part), table(kb_part)
    errors = [] if commands else ["README にコマンドの表が無い"]
    for name, verdict in commands.items():
        if (verdict != "入れない") != (name in heads):
            errors.append(f"README の {name}（{verdict}）が設定と違う")
    for name in sorted(set(kb) | set(policy["kb"])):
        expected = "入れた" if policy["kb"].get(name) else "入れない"
        if name not in policy["kb"] or kb.get(name) != expected:
            errors.append(f"README の kb {name}（{kb.get(name)}）が表と違う")
    return errors


def main(argv):
    path = Path(argv[1]) if len(argv) > 1 else HERE / "settings.unattended.json"
    policy = json.loads((HERE / "unattended_policy.json").read_text(encoding="utf-8"))
    try:
        settings = json.loads(path.read_text(encoding="utf-8"))
    except ValueError as e:
        print(f"JSON として読めない: {e}")
        return 1
    errors = settings_errors(settings, policy)
    if not errors:
        readme = (HERE / "README.md").read_text(encoding="utf-8")
        errors = readme_errors(readme, settings, policy)
    for error in errors:
        print(error)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
