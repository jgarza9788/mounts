#!/usr/bin/env bash
# Run: bash tests/refresh-guard.test.sh
# Static guard for the list poll in Mounts.qml (the QML itself needs the shell to run):
# the 5 s poll must be single-flight and every `list` helper must carry a deadline,
# so a stalled share cannot stack mountsctl processes.
set -u
here="$(cd "$(dirname "$0")/.." && pwd)"
q="$here/Mounts.qml"
fails=0
check() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fails=$((fails+1)); fi; }

refresh="$(sed -n '/^  function refresh() {/,/^  }/p' "$q")"
check "refresh() returns early while a list helper runs" 'grep -q "if (root.listBusy)" <<<"$refresh"'
check "refresh() clears the busy flag in its callback" 'grep -q "root.listBusy = false" <<<"$refresh"'
check "refresh() passes the list deadline" 'grep -q "root.listTimeoutMs" <<<"$refresh"'
check "a refresh requested while busy is queued, not dropped" 'grep -q "listQueued = true" <<<"$refresh"'
check "ctlRun takes an optional deadline" 'grep -q "function ctlRun(args, stdinJson, done, timeoutMs)" "$q"'
check "the process kills and answers on timeout" 'grep -q "mountsctl timed out" "$q"'
check "the deadline stops once answered" 'grep -q "p.deadline.stop()" "$q"'
check "the poll interval is still 5 s" 'grep -q "interval: 5000; repeat: true" "$q"'
exit $fails
