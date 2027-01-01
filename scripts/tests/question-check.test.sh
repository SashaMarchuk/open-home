#!/usr/bin/env bash
# Tests of what may never happen in the check for answered questions (scripts/questions check, lib/question-check,
# home-log answer --source chat:): a check that is off or runs twice, an agent's words taken for the owner's, one
# person's words for another's, a chat of another home, a message that blocks the check, and output that lies.
# No network and no model: gh is the stub, the model is a command that prints a prepared answer.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/question-check-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)
export PATH="$SRC/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/gh" HOME_LOG_SETTLE=0 CODEX_HOME="$T/codex" QUESTIONS_CHECK_LAG=0 XDG_CONFIG_HOME="$T/xdg"
unset TERM_SH_MACHINE_CONF CLAUDE_CODE_SESSION_ID CODEX_THREAD_ID CLAUDECODE GH_CONFIG_DIR HOME_ROOT HOME_REPO
H="$T/home"; S="$H/.local/questions"; mkdir -p "$H/.local" "$GH_STUB_DIR" "$T/chats/p" "$T/out" "$T/peer/.local"
cp -R "$SRC/scripts" "$SRC/templates" "$H/"; git -C "$H" init -q
printf 'repo=test/home\nlabels.needs_owner=needs-test\ntranscripts.paths=%s\nquestions.check_command=%s\nhomes.peer.path=%s\n' "$T/chats" "$T/model" "$T/peer" > "$H/home.config"
HL="$H/scripts/home-log"; QS="$H/scripts/questions"
FAILN=0; PASS=0
bad() { FAILN=$((FAILN + 1)); echo "FAIL: $*"; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); else bad "$d"; fi; }
no() { ! "$@"; }
eq() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else bad "$1: got '$2', want '$3'"; fi; }
rc() { "$@" >"$T/out/o" 2>"$T/out/e"; echo $?; }
at() { python3 -c 'import datetime,sys; print((datetime.datetime.now(datetime.timezone.utc)+datetime.timedelta(seconds=int(sys.argv[1]))).strftime("%Y-%m-%dT%H:%M:%SZ"))' "$1"; }
ask() { local n; n=$("$HL" new --title "$1" --body b --ready 2>/dev/null); { printf 'Context: The shed.\nQuestion: %s\nRecommend: Yes.\n' "$1"; [ -z "${2:-}" ] || echo "For: $2"; } > "$T/m"; "$HL" ask "$n" --file "$T/m" --run-id a 2>/dev/null; }
rec() { jq -cn --arg cwd "${3:-$H}" --arg t "$NOW" 'def typed($x): {type: "user", origin: {kind: "human"}, promptSource: "typed", message: {content: $x}};
  def asked($q; $a): {type: "user", toolUseResult: {answers: {($q): $a}}, message: {content: []}}; ('"$2"') | {cwd: $cwd, timestamp: $t} + .' > "$T/chats/p/$1.jsonl"; }
model() { printf '#!/bin/bash\ncat > "%s"\necho x >> "%s"\n%s\ncat <<"A"\n%s\nA\n' "$T/out/prompt" "$T/out/calls" "${2:-}" "$1" > "$T/model"; chmod +x "$T/model"; }
says() { jq -cn --arg id "$1" --arg q "$3" --arg a "${4:-x}" --argjson n "$2" '[{id: $id, turn: $n, quote: $q, verdict: "answered", answer: $a}]'; }
calls() { cat "$T/out/calls" 2>/dev/null | grep -c x; }
turn() { awk -v w="$1" '/^--- turn/ { n = $3 + 0 } index($0, w) { print n; exit }' "$T/out/prompt"; }
again() { rm -rf "$S"; : > "$T/out/calls"; : > "$T/out/prompt"; }
sum() { printf '%s' "$1" | tr -d ' \t\r\n' | { shasum -a 256 2>/dev/null || sha256sum; } | cut -d' ' -f1; }

q=""
fresh() { # each part starts with one open question of its own, so a part that fails does not touch the next one
  [ -z "$q" ] || "$HL" answer "$q" --drop "next part" >/dev/null 2>&1; rm -f "$T/chats/p/"*
  q=$(ask "Which colour?"); sleep 1.1; NOW=$(at 0); sleep 1.1; asked=2; typed=1; brief=0; again
  rec s-one 'typed("the brief says paint it purple"), typed("paint it green please"), asked("Which colour?"; "Dark green please")'
}
fresh

# ---------------------------------------------------------------- 1 off
echo 'questions.check=off' > "$H/.local/config"; model '[]'
eq "off: exit 0, no model" "$(rc "$QS" check) $(calls)" "0 0"
eq "off: one line says so" "$(cat "$T/out/o")" "not checked: questions.check=off in this home"
eq "off: --days too" "$(rc "$QS" check --days 7 --model big) $(calls)" "0 0"
: > "$H/.local/config"

# ---------------------------------------------------------------- 2 whose words
again; model '[]'; "$QS" check > "$T/out/o"; eq "the order of the turns" "$(turn "purple") $(turn "paint it green") $(turn "Dark green")" "$brief $typed $asked"
again; model "$(says "$q" "$typed" "paint it green")"; "$QS" check > "$T/out/o"
check "a typed message is unclear at most" sh -c 'grep -q "^UNCLEAR" "$1" && ! grep -q "^ANSWERED" "$1"' _ "$T/out/o"
again; model "$(says "$q" "$brief" "paint it purple")"; "$QS" check > "$T/out/o"; check "a short brief is no answer" no grep -q "^ANSWERED" "$T/out/o"
again; model "$(says "$q" "$asked" "dark green please")"; "$QS" check > "$T/out/o"; check "an answer of the ask tool is one" grep -q "^ANSWERED? $q" "$T/out/o"
eq "quote: a short brief" "$(rc "$HL" answer "$q" --text x --source "chat:s-one@$NOW" --quote "paint it purple" --work)" 3
eq "quote: a typed message" "$(rc "$HL" answer "$q" --text x --source "chat:s-one@$NOW" --quote "paint it green" --work)" 3
check "it says how to go on" grep -q "ask tool" "$T/out/e"
mkdir -p "$T/xdg/open-home"; M="$T/xdg/open-home/typed.log"   # the record of the computer: homes that do not name each other
printf '%s %s dialog\n' "$NOW" "$(sum "Dark green please")" > "$M"; printf '%s %s\n' "$NOW" "$(sum "paint it green please")" > "$T/peer/.local/typed.log"
again; model '[]'; "$QS" check >/dev/null; check "what a script typed is left out, from another home too" no grep -q "green" "$T/out/prompt"
eq "quote: an answer a script typed into the dialog" "$(rc "$HL" answer "$q" --text x --source "chat:s-one@$NOW" --quote "dark green please" --work)" 3
{ printf '%s %s\n' "$NOW" "$(sum "Dark green please")"; printf '%s %s dialog\n' "$(at -3600)" "$(sum "Dark green please")"; } > "$M"
again; "$QS" check >/dev/null; check "typed as a message, or into a dialog an hour ago, it hides no answer of the ask tool" grep -q "Dark green" "$T/out/prompt"
printf '%s %s\n' "$(at -3600)" "$(sum "paint it green please")" > "$M"; again; "$QS" check >/dev/null; check "a message a script typed is left out for a day, from a home nobody names too" no grep -q "paint it green" "$T/out/prompt"
jq -cn --arg cwd "$H" --arg t "$NOW" '{type: "session_meta", timestamp: $t, payload: {cwd: $cwd}}, {type: "realtime_item", timestamp: $t, payload: {role: "user", text: "Dark green by voice"}}' > "$T/chats/p/s-voice.jsonl"
printf '%s %s\n' "$NOW" "$(sum "Dark green by voice")" > "$M"; again; "$QS" check >/dev/null; check "what the owner says by voice is never taken for a script's" grep -q "Dark green by voice" "$T/out/prompt"; rm "$T/chats/p/s-voice.jsonl"
rm "$M"; printf '2020-01-01T00:00:00Z %s\n' "$(sum "Dark green please")" > "$H/.local/typed.log"
again; "$QS" check >/dev/null; check "the same words typed by a script long ago hide nothing" grep -q "Dark green" "$T/out/prompt"
rm "$H/.local/typed.log" "$T/peer/.local/typed.log"

# ---------------------------------------------------------------- 3 one check at a time
fresh; model "$(says "$q" "$asked" "dark green please")" 'touch "'"$T"'/out/started"; i=0; while [ ! -e "'"$T"'/out/go" ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i + 1)); done'
"$QS" check > "$T/out/first" 2>&1 & p=$!
i=0; while [ ! -e "$T/out/started" ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
( i=0; while [ ! -e "$T/out/go" ] && [ $i -lt 80 ]; do sleep 0.1; i=$((i + 1)); done; touch "$T/out/go" ) & w=$!   # an older release would wait here for its own model call
eq "a second check: exit 0" "$(rc "$QS" check)" 0; check "it says that one is running" grep -q "^not checked: another check" "$T/out/o"
touch "$T/out/go"; wait "$p"; wait "$w"
eq "one model call, one mark" "$(calls) $(grep -c . "$S/marks.jsonl")" "1 1"
again; mkdir -p "$S"; echo 999999 > "$S/check.lock"; model '[]'; "$QS" check >/dev/null; eq "a lock file of a dead process blocks nothing" "$(calls)" 1

# ---------------------------------------------------------------- 4 a very large message
fresh
rec s-big '("filler words " * 12000 + "the lid stays open") as $x | typed("b"), asked("Lid?"; $x)'
again; printf '#!/bin/bash\ncat > "%s/p"\n[ "$(wc -c < "%s/p")" -lt 70000 ] || { echo "too long" >&2; exit 1; }\ncat "%s/p" >> "%s"\necho x >> "%s"\necho "[]"\n' "$T/out" "$T/out" "$T/out" "$T/out/prompt" "$T/out/calls" > "$T/model"; : > "$T/out/prompt"
eq "a message larger than a model call is read" "$(rc "$QS" check)" 0; check "to its end" grep -q "the lid stays open" "$T/out/prompt"
check "the log says that it was split" grep -q "split: the turn of $NOW in session s-big" "$S/check.log"
again; : > "$T/out/prompt"
printf '#!/bin/bash\ncat > "%s/p"\necho x >> "%s"\n[ "$(grep -c x "%s")" != 2 ] || exit 1\necho "[]"\n' "$T/out" "$T/out/calls" "$T/out/calls" > "$T/model"
eq "the second call fails: exit 3" "$(rc "$QS" check)" 3; check "the time does not move" no test -e "$S/read-until"; k=$(calls)
"$QS" check > "$T/out/o"; total=$(sed -n 's/.* \([0-9]*\) model call(s).*/\1/p' "$T/out/o"); full=$(( $(calls) - k ))
again; model '[]'; "$QS" check > "$T/out/o"; all=$(calls); eq "only the part that failed is read again" "$k $full $total" "$all 1 1"
rm "$T/chats/p/s-one.jsonl"; rec s-big '("filler words " * 6000 + "the lid stays open") as $x | typed("b"), asked("Lid?"; $x)'
again; printf '#!/bin/bash\ncat > "%s/p"\nif grep -q "stays open" "%s/p"; then cat <<"A"\n%s\nA\nelse cat <<"A"\n%s\nA\nfi\n' "$T/out" "$T/out" "$(says "$q" 1 "the lid stays open")" "$(says "$q" 1 "filler words" | jq -c '.[0].verdict = "unclear"')" > "$T/model"
"$QS" check > "$T/out/o"; check "a clear decision in a later piece wins over an unclear one" sh -c 'grep -q "^UNCLEAR" "$1" && grep -q "^ANSWERED" "$1" && "$2" list | grep "^$3 " | grep -q "the lid stays open"' _ "$T/out/o" "$QS" "$q"
"$QS" dismiss "$q" >/dev/null; "$QS" check --days 7 > "$T/out/o"; check "dismissed, it does not come back" grep -q " 0 marked" "$T/out/o"
model '[]'; rec s-big 'typed("b"), (range(12) | asked("Lid \(.)?"; "filler words " * 3800 + "end \(.)"))'
again; "$QS" check > "$T/out/o"; eq "one hourly check has a limit" "$(calls)" 10; check "and says what is left" grep -q "2 part(s) left for the next check" "$T/out/o"
"$QS" check > "$T/out/o"; eq "the next one reads the rest" "$(calls)" 12; check "then the time moves" test -e "$S/read-until"

# ---------------------------------------------------------------- 4b a part without a usable answer
# the model never answers with a list when it sees the bad turn; $1: how it fails
balks() { printf '#!/bin/bash\ncat > "%s/p"\ncat "%s/p" >> "%s/prompt"\necho x >> "%s/calls"\nif grep -q "%s" "%s/p"; then %s; else echo "[]"; fi\n' "$T/out" "$T/out" "$T/out" "$T/out" "$2" "$T/out" "$1" > "$T/model"; : > "$T/out/prompt"; : > "$T/out/calls"; }
fresh; rec s-one 'typed("b"), asked("Lid?"; "the bad turn"), (range(5) | asked("Lid \(.)?"; "filler words " * 1400 + "good \(.)"))'
balks 'echo "I cannot help with that"' "the bad turn"
eq "the first try: exit 3" "$(rc "$QS" check)" 3; check "what comes later is read" grep -q "good 4" "$T/out/prompt"; check "the time does not move" no test -e "$S/read-until"
eq "the second try: exit 3" "$(rc "$QS" check)" 3; : > "$T/out/prompt"
eq "the third try: the check is complete" "$(rc "$QS" check)" 0; check "the output names what is left out" grep -q "^LEFT OUT  the answer of $NOW in session s-one: " "$T/out/o"
eq "only the bad turn is" "$(grep -c '^LEFT OUT' "$T/out/o")" 1
check "the log names it" grep -q "left out: the answer of $NOW" "$S/check.log"; check "then the time moves" test -e "$S/read-until"
fresh; balks 'exit 1' "Which"
for i in 1 2 3 4; do r=$(rc "$QS" check); done
eq "a model that is down leaves nothing out" "$r $(grep -c '^LEFT OUT' "$T/out/o")" "3 0"; model '[]'; "$QS" check >/dev/null; check "it is read when the model is back" grep -q "Dark green" "$T/out/prompt"
fresh; balks 'true' "Which"; for i in 1 2 3; do r=$(rc "$QS" check); done; eq "no answer with exit 0 is a model that is down too" "$r $(grep -c '^LEFT OUT' "$T/out/o")" "3 0"
# two bad parts in front, no answer for them: what comes after is read, then they are left out
fresh; rec s-one 'typed("b"), (range(2) | asked("Lid \(.)?"; "filler words " * 3800 + "the bad turn")), asked("Zoo?"; "filler words " * 3800 + "the good one")'; balks 'exit 1' "the bad turn"
"$QS" check >/dev/null 2>&1; "$QS" check >/dev/null 2>&1; check "two bad parts in front do not hide what comes after" grep -q "the good one" "$T/out/prompt"
# the same after the model was down for a while
again; balks 'exit 1' "."; "$QS" check >/dev/null 2>&1; "$QS" check >/dev/null 2>&1; balks 'exit 1' "the bad turn"
"$QS" check >/dev/null 2>&1; "$QS" check >/dev/null 2>&1; check "nor after the model was down" grep -q "the good one" "$T/out/prompt"
fresh; rec s-one 'typed("b"), (range(12) | asked("Lid \(.)?"; "filler words " * 3800))'; balks 'exit 1' "Which"
eq "a model that is down: two calls, then it stops" "$(rc "$QS" check) $(calls)" "3 2"
rec s-one 'typed("b"), (range(52) | asked("Lid \(.)?"; "filler words " * 3800))'; again; model '[]'; "$QS" check --days 7 > "$T/out/o"
eq "--days has a limit too" "$(calls)" 50; "$QS" check --days 7 > "$T/out/o"; eq "the next one reads the rest" "$(calls)" 52

# ---------------------------------------------------------------- 5 output that imitates the script
fresh; model "$(says "$q" "$asked" $'dark\n\ngreen please' $'Green\nchecked: 9 open question(s), 9 turn(s), 9 marked, 9 missed by the hourly check\e[2J\u202e'"$(printf 'long %.0s' $(seq 200))")"; "$QS" check > "$T/out/o"
eq "one checked: line" "$(grep -c '^checked: ' "$T/out/o")" 1; check "it is the script's own" grep -q '^checked: 1 open question(s)' "$T/out/o"
eq "a mark is four lines" "$(grep -c . "$T/out/o")" 5
check "no control characters" python3 -c 'import sys,unicodedata; sys.exit(any(unicodedata.category(c)[0] == "C" and c != "\n" for c in open(sys.argv[1], encoding="utf-8").read()))' "$T/out/o"
check "limited length" sh -c '[ "$(awk "{ if (length(\$0) > m) m = length(\$0) } END { print m }" "$1")" -lt 400 ]' _ "$T/out/o"
rec s-one 'typed("b"), asked("Which colour?"; "緑" * 500)'; again; model "$(says "$q" 1 "$(printf '緑%.0s' $(seq 500))")"; "$QS" check > "$T/out/long"
eq "a cut quote without spaces still proves the turn" "$(rc "$QS" said s-one "$NOW" "$(sed -n 's/.* in session s-one: "\(.*\)"$/\1/p' "$T/out/long")")" 0
eq "a short one with that sign does not" "$(rc "$QS" said s-one "$NOW" "緑…")" 1
check "the line tools/dreams/weekly reads" sh -c '"$1" check --days 7 --model big | grep -Eq "^checked: .* [0-9]+ marked, .* [0-9]+ missed by the hourly check"' _ "$QS"

# ---------------------------------------------------------------- 6 folders
fresh
rec s-far 'typed("b"), asked("Which colour?"; "Bright red please")' "$T/elsewhere"
eq "a quote from a session of another folder" "$(rc "$HL" answer "$q" --text Red --source "chat:s-far@$NOW" --quote "bright red please" --work)" 3
echo "questions.check_folders=$H,$T/else*" > "$H/.local/config"; eq "the same session when its folder belongs to the home" "$(rc "$QS" said s-far "$NOW" "bright red please")" 0; : > "$H/.local/config"

# ---------------------------------------------------------------- 7 QUESTIONS.md and git
F="$H/QUESTIONS.md"; rm -f "$F"; fresh   # removed first: ask makes an existing file again in the background
mv "$H/.git/info/exclude" "$T/exclude"; mkdir "$H/.git/info/exclude"
eq "git cannot be told to ignore it: exit 5" "$(rc "$QS" file)" 5; check "nothing is written" no test -e "$F"
check "the count is printed, and why" sh -c 'grep -q "^Questions: 1 open" "$1/o" && grep -q "git does not ignore it" "$1/e"' _ "$T/out"
again; model '[]'; eq "a check is still a good check" "$(rc "$QS" check)" 0
rmdir "$H/.git/info/exclude"; mv "$T/exclude" "$H/.git/info/exclude"; "$QS" file >/dev/null; check "written when git ignores it" test -e "$F"

# ---------------------------------------------------------------- 8 for whom
fresh
a=$(ask "Which lamp?" OwnerA); b=$(ask "Which rug?" ownerb); sleep 1.1; NOW=$(at 0); sleep 1.1
rec s-one 'typed("b"), asked("Lamp?"; "The tall one please")'
asked_for() { again; model "$(says "$1" 0 x)"; "$QS" check > "$T/out/o"; sed -n 's/^Which \(.*\)?$/\1/p' "$T/out/prompt" | sort | tr '\n' ' '; }
eq "no questions.me: only questions for everybody" "$(asked_for "$a")" "colour "; check "it says what is missing" grep -q "left out: 2 question(s) that name a person; set questions.me" "$T/out/o"
eq "chat: no questions.me, a question for a person" "$(rc "$HL" answer "$a" --text Tall --source "chat:s-one@$NOW" --quote "the tall one" --work)" 3
echo 'questions.me=OwnerB' > "$H/.local/config"; eq "questions.me: that person's and everybody's" "$(asked_for "$b")" "colour rug "
eq "chat: an answer to another person's question" "$(rc "$HL" answer "$a" --text Tall --source "chat:s-one@$NOW" --quote "the tall one" --work)" 3; check "it names the person" grep -q "for OwnerA" "$T/out/e"
echo 'questions.me=ownera' > "$H/.local/config"; eq "chat: the person's own answer, in any letter case" "$(rc "$HL" answer "$a" --text Tall --source "chat:s-one@$NOW" --quote "the tall one" --work)" 0

echo "question-check: $PASS passed, $FAILN failed"
[ "$FAILN" = 0 ]
