#!/bin/sh
# 無人ジョブ用の許可リストの検査をまとめて実行する。
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cd "$here"
bash -n check.sh
shellcheck check.sh
jq . settings.unattended.json > /dev/null
jq . unattended_policy.json > /dev/null
python3 unattended_check.py
python3 -m unittest test_unattended_check
