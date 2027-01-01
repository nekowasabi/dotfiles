#!/bin/sh
# Runs hr.sh with fake hc / herdr-app: a tab given to the agent is parked while its view lives.
# Usage: sh herdr/test_hr.sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bin=$tmp/.local/bin
mkdir -p "$bin"
export HR_TEST_LOG="$tmp/log"
: >"$HR_TEST_LOG"
cat >"$bin/hc" <<'E'
#!/bin/sh
case $1 in
  run)
    echo "$*" | tr '\n' ' ' >>"$HR_TEST_LOG"
    echo >>"$HR_TEST_LOG"
    case "$*" in *"--label view="*) ;; *) exit 0 ;; esac
    while [ "$1" != -- ]; do shift; done
    shift
    "$@"
    ;;
  events)
    echo '{"seq":1,"terminals":[{"address":"t1","labels":{"agent":"codex"}}]}'
    echo '{"params":{"data":{"labels":{"agent":"codex","where":"x"}},"terminal":"t8","type":"labels"}}'
    echo '{"params":{"data":{"labels":{"herdr.space":"hr","herdr.tab":"tb1"}},"seq":2,"terminal":"t1","type":"labels"}}'
    ;;
  attach) sleep 1 ;;
esac
E
cat >"$bin/herdr-app" <<'E'
#!/bin/sh
echo "herdr-app $*" >>"$HR_TEST_LOG"
E
printf '#!/bin/sh\n' >"$bin/codex"
chmod +x "$bin"/*

name=$(HOME=$tmp HR_ORIGIN=test sh "$here/hr.sh" codex </dev/null)
fail() { echo "FAIL: $1"; cat "$HR_TEST_LOG"; exit 1; }
grep -q -- "--name v-$name --label view=$name --label herdr.space=hr --label herdr.tab=$name" "$HR_TEST_LOG" || fail "view labels"
[ "$(grep -c '^herdr-app ' "$HR_TEST_LOG")" = 1 ] || fail "parks once, only for a tab label"
grep -qx 'herdr-app do terminal.park --terminal t1' "$HR_TEST_LOG" || fail "parks the agent by address"
echo "ok"
