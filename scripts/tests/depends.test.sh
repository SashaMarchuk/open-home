#!/usr/bin/env bash
# Tests of "blocked by" between issues: home-log depends, new --blocked-by, and home-status. gh is the stub.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/depends-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
export PATH="$SRC/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/gh" HOME_LOG_SETTLE=0
unset CLAUDE_CODE_SESSION_ID CODEX_THREAD_ID GH_CONFIG_DIR HOME_ROOT HOME_REPO
H="$T/home"; mkdir -p "$H/.local" "$GH_STUB_DIR"; cp -R "$SRC/scripts" "$H/"; printf 'repo=test/home\n' > "$H/home.config"
HL="$H/scripts/home-log"; PASS=0; FAILN=0
eq() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else FAILN=$((FAILN + 1)); echo "FAIL: $1: got '$2', want '$3'"; fi; }
rc() { "$@" >"$T/out" 2>"$T/err"; echo $?; }
status() { "$H/scripts/home-status" | grep -E '^(ready|waiting|claimed) '; }
close() { gh api -X PATCH "repos/$1/issues/$2" -f state=closed >/dev/null; }
count() { gh api repos/test/home/issues?state=all --jq length; }

"$HL" new --title "Buy paint" --body b --ready >/dev/null; "$HL" new --title "Paint" --body b --ready >/dev/null
gh api -X POST repos/test/shop/issues -f title="Order brushes" >/dev/null

eq "add" "$("$HL" depends 2 --blocked-by 1)" "test/home#1 Buy paint"
eq "add again" "$("$HL" depends 2 --blocked-by '#1')" "test/home#1 Buy paint"
eq "status: the blocked one waits, after the ready one" "$(status)" "ready #1 Buy paint
waiting #2 Paint"
eq "another repo" "$("$HL" depends 2 --blocked-by test/shop#1)" "test/home#1 Buy paint
test/shop#1 Order brushes"
close test/home 1
eq "a closed blocker counts no more" "$("$HL" depends 2)" "test/shop#1 Order brushes"
eq "status: still waiting" "$(status)" "waiting #2 Paint"
eq "start works and names the blocker" "$("$HL" start 2 --run-id r1 2>&1 >/dev/null)" "home-log: still blocked by test/shop#1 Order brushes"
eq "a claimed issue is claimed, not waiting" "$(status)" "claimed #2 Paint"
"$HL" finish 2 --run-id r1 --release later >/dev/null
eq "remove" "$("$HL" depends 2 --not-blocked-by test/shop#1)" ""
eq "remove again" "$(rc "$HL" depends 2 --not-blocked-by test/shop#1)" 0
eq "status: ready again" "$(status)" "ready #2 Paint"

n=$("$HL" new --title "Hang pictures" --body b --ready --blocked-by 2)
eq "new: stdout is the number" "$n" 3
eq "new: linked" "$("$HL" depends 3)" "test/home#2 Paint"
eq "new again: the same issue, linked once" "$("$HL" new --title "Hang pictures" --body b --ready --blocked-by 2 2>/dev/null) $("$HL" depends 3 | wc -l | tr -d ' ')" "3 1"
eq "new: no such blocker" "$(rc "$HL" new --title "Lost" --body b --blocked-by 99)" 6
eq "new: nothing was created then" "$(count)" 3
eq "new: the link fails" "$(GH_STUB_FAIL_MATCH=dependencies rc "$HL" new --title "Clean up" --body b --blocked-by 2)" 6
eq "new: the link fails, and the text says what to run" "$(grep -c "#4 exists.*home-log depends 4" "$T/err")" 1
eq "depends: GitHub fails" "$(GH_STUB_FAIL_MATCH=dependencies rc "$HL" depends 3)" 6
eq "start: GitHub fails to say, the claim holds" "$(GH_STUB_FAIL_MATCH=dependencies rc "$HL" start 3 --run-id r2)" 0
eq "itself" "$(rc "$HL" depends 3 --blocked-by 3)" 2
eq "no number" "$(rc "$HL" depends 3 --blocked-by paint)" 2
eq "not with finish" "$(rc "$HL" finish 3 --blocked-by 2)" 2

echo "depends: $PASS passed, $FAILN failed"
[ "$FAILN" = 0 ]
