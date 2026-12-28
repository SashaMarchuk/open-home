#!/usr/bin/env bash
# Tests of QUESTIONS.md (scripts/questions file), the Look field, and the check for questions answered in a chat
# (scripts/questions check, lib/question-check, home-log answer --source chat:).
# No network and no model: gh is the stub, the model is a command that prints a prepared answer.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/question-file-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
T=$(cd "$T" && pwd -P)
export PATH="$SRC/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/gh" HOME_LOG_SETTLE=0 CODEX_HOME="$T/codex" QUESTIONS_CHECK_LAG=0
unset CLAUDE_CODE_SESSION_ID CODEX_THREAD_ID CLAUDECODE GH_CONFIG_DIR HOME_ROOT HOME_REPO
H="$T/home"; mkdir -p "$H/.local" "$GH_STUB_DIR" "$T/chats/p" "$T/out"; cp -R "$SRC/scripts" "$SRC/templates" "$H/"; git -C "$H" init -q
printf 'repo=test/home\nlabels.needs_owner=needs-test\ntranscripts.paths=%s\nquestions.check_command=%s\n' "$T/chats" "$T/model" > "$H/home.config"
echo 8000001000 > "$GH_STUB_DIR/comment_counter"
HL="$H/scripts/home-log"; QS="$H/scripts/questions"; F="$H/QUESTIONS.md"; R=repos/test/home
FAILN=0; PASS=0
bad() { FAILN=$((FAILN + 1)); echo "FAIL: $*"; }
check() { local d=$1; shift; if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); else bad "$d"; fi; }
no() { ! "$@"; }
eq() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else bad "$1: got '$2', want '$3'"; fi; }
rc() { "$@" >"$T/out/o" 2>"$T/out/e"; echo $?; }
new() { "$HL" new --title "$1" --body b --ready 2>/dev/null; }
item() { printf 'Context: The shed has two doors.\nQuestion: %s\nRecommend: The back door.\nLinks: https://example.org/shed\n' "$1"; }
section() { awk -v s="## $1" 'index($0, "## ") == 1 { on = index($0, s) == 1 } on' "$F"; }
settle() { local i=0; while [ $i -lt 50 ] && ! "$@" >/dev/null 2>&1; do sleep 0.2; i=$((i + 1)); done; "$@"; }   # the file follows in the background

# ---------------------------------------------------------------- the file
n=$(new Shed); item "Which door?" > "$T/q"; id=$("$HL" ask "$n" --file "$T/q" --run-id a)
check "no file until it is made once" no test -e "$F"
{ item "Which picture?"; echo "Look: https://example.org/pictures"; } > "$T/m"; look=$("$HL" ask "$n" --file "$T/m" --run-id a)
item "Which month?" > "$T/m"; held=$("$HL" ask "$n" --file "$T/m" --run-id a); "$HL" answer "$held" --later "the frost" >/dev/null
eq "file: prints the count line" "$("$QS" file)" "Questions: 2 open, 1 of them to look at on a screen, 1 put off"
check "the top says what it is" grep -q "Do not edit it" "$F"
check "a plain question" sh -c 'printf "%s" "$1" | grep -q "### Which door?" && printf "%s" "$1" | grep -q "The shed has two doors" && printf "%s" "$1" | grep -q "example.org/shed"' _ "$(section "Active: to answer")"
check "one to look at stands apart" sh -c 'printf "%s" "$1" | grep -q "### Which picture?" && ! printf "%s" "$1" | grep -q "Which door"' _ "$(section "Active: to look at")"
check "one put off stands apart" sh -c 'printf "%s" "$1" | grep -q "### Which month?" && printf "%s" "$1" | grep -q "waits for: the frost"' _ "$(section "Active: put off")"
check "git ignores it without a line in .gitignore" git -C "$H" check-ignore -q QUESTIONS.md
"$QS" file >/dev/null; eq "the ignore line is written once" "$(grep -c QUESTIONS.md "$H/.git/info/exclude")" 1
"$QS" prompt > "$T/out/p" 2> "$T/out/e"; check "the interview leaves out what needs a screen" sh -c 'grep -q "Which door" "$1/p" && ! grep -q "Which picture" "$1/p" && grep -q "left out: 1 to look at on a screen" "$1/e"' _ "$T/out"
"$HL" answer "$id" --text "The back door." --source ask-tool --work >/dev/null
check "an answer moves the question to the archive" settle sh -c 'awk "/^## Archive/ { a = 1 } a" "$1" | grep -q "Which door"' _ "$F"
check "and out of the active ones" sh -c '! printf "%s" "$1" | grep -q "Which door"' _ "$(section "Active: to answer")"
check "an answered question names its answer" sh -c 'printf "%s" "$1" | grep -q "The back door"' _ "$(section Archive)"
for i in $(seq 51); do new "Filler $i" >/dev/null; done
jq '.updated_at = "2020-01-01T00:00:00Z" | .labels = []' "$GH_STUB_DIR/test__home/issues/$n.json" > "$T/j" && cp "$T/j" "$GH_STUB_DIR/test__home/issues/$n.json"
"$QS" file >/dev/null; check "an old answer stays in the archive" sh -c 'printf "%s" "$1" | grep -q "Which door"' _ "$(section Archive)"
jq '.labels = ["needs-test"]' "$T/j" > "$GH_STUB_DIR/test__home/issues/$n.json"
cp "$F" "$T/before"; eq "GitHub not readable: exit 6" "$(GH_STUB_FAIL_MATCH=graphql rc "$QS" file)" 6; eq "only the archive not readable: the count is printed, exit 6" "$(GH_STUB_FAIL_MATCH="search.query:" rc "$QS" file) $(grep -c "^Questions:" "$T/out/o")" "6 1"; check "then the old file stays" cmp "$F" "$T/before"
sed '1s/ at [^ ]* -->/ at 2999-01-01T00:00:00Z -->/' "$F" > "$T/newer"; cp "$T/newer" "$F"; "$QS" file >/dev/null; check "a file made from a later read is not overwritten" cmp "$F" "$T/newer"
echo mine > "$F"; eq "a file of the owner's own: refused" "$(rc "$QS" file)" 5; eq "and unchanged" "$(cat "$F")" mine; rm "$F"
cp "$SRC/CLAUDE.md" "$H/"; touch "$F"; git -C "$H" add -f QUESTIONS.md; "$H/scripts/checks/run" > "$T/out/c" 2>&1; check "the repo check refuses it in git" grep -q "QUESTIONS.md is a made file" "$T/out/c"
git -C "$H" rm -q --cached QUESTIONS.md; rm "$F"; "$QS" file >/dev/null

# ---------------------------------------------------------------- the check
at() { python3 -c 'import datetime,sys; print((datetime.datetime.now(datetime.timezone.utc)+datetime.timedelta(seconds=int(sys.argv[1]))).strftime("%Y-%m-%dT%H:%M:%SZ"))' "$1"; }
chat() { # chat <session> <cwd> <jq lines>: a Claude Code record
  jq -cn --arg cwd "$2" --arg t "$NOW" "$3 | {cwd: \$cwd, timestamp: \$t} + ." > "$T/chats/p/$1.jsonl"; }
model() { printf '#!/bin/sh\ncat > "%s"\necho x >> "%s"\ncat <<"A"\n%s\nA\n' "$T/out/prompt" "$T/out/calls" "$1" > "$T/model"; chmod +x "$T/model"; }
calls() { cat "$T/out/calls" 2>/dev/null | grep -c x; }
turn() { awk -v w="$1" '/^--- turn/ { n = $3 + 0 } index($0, w) { print n; exit }' "$T/out/prompt"; }
n=$(new Paint); item "Which colour?" > "$T/m"; q=$("$HL" ask "$n" --file "$T/m" --run-id a); item "Which brush?" > "$T/m"; q2=$("$HL" ask "$n" --file "$T/m" --run-id a)
model '[]'; eq "no new words: no model call" "$(rc "$QS" check) $(calls)" "0 0"; sleep 1.1
NOW=$(at 0); sleep 1.1
typed='{type: "user", origin: {kind: "human"}, message: {content: $x}}'
chat s-mine "$H" '("the words that opened the session" as $x | '"$typed"'), ("Paint it green, please" as $x | '"$typed"'), {type: "user", message: {content: "TOOL OUTPUT blue"}}, {type: "user", origin: {kind: "task-notification"}, message: {content: "NOTICE blue"}},
  {type: "user", isSidechain: true, origin: {kind: "human"}, message: {content: "SUBAGENT blue"}}, {type: "user", origin: {kind: "human"}, message: {content: "<cross-session-message>PEER blue"}}, {type: "assistant", message: {content: "ASSISTANT blue"}},
  {type: "attachment", attachment: {type: "queued_command", origin: {kind: "human"}, prompt: "typed while busy"}},
  {type: "user", toolUseResult: {answers: {"Flat or round brush?": "Round", "A round lid?": "Round", "Which paint?": "A green one, please"}}, message: {content: []}}'
jq -cn --arg cwd "$H" --arg t "$NOW" '{cwd: $cwd, timestamp: $t, type: "user", origin: {kind: "human"}, message: {content: ("brief " * 100 + "the owner wants purple paint")}}' > "$T/chats/p/s-brief.jsonl"
chat s-other "$T/elsewhere" '"SECRET of another home" as $x | '"$typed"
model "[{\"id\": \"$q\", \"turn\": 0, \"quote\": \"paint it red\", \"verdict\": \"answered\", \"answer\": \"Red\"}]"
c=$(calls); QUESTIONS_CHECK_LAG=60 "$QS" check > "$T/out/o"; eq "a message of the last minute waits for the next check" "$(calls)" "$c"
eq "check runs, and reads it" "$(rc "$QS" check)" 0
check "the owner's words reach the model: typed, typed while busy, the ask tool" sh -c 'grep -q "Paint it green" "$1" && grep -q "typed while busy" "$1" && grep -q "ANSWER: Round" "$1"' _ "$T/out/prompt"
eq "one word given to two questions of a dialog is two answers" "$(grep -c "^ANSWER: Round$" "$T/out/prompt")" 2
check "nobody else's words do" no grep -qE "purple|PEER|TOOL OUTPUT|NOTICE|SUBAGENT|ASSISTANT" "$T/out/prompt"
check "a folder outside this home is not read" no grep -q SECRET "$T/out/prompt"
check "a quote that is not there marks nothing" sh -c 'grep -q "0 marked, 1 thrown away" "$1" && grep -q "quote not in that turn" "$2"' _ "$T/out/o" "$H/.local/questions/check.log"
c=$(calls); "$QS" check >/dev/null; eq "read once: the next check calls no model" "$(calls)" "$c"
green=$(turn "A green one"); round=$(turn "ANSWER: Round")
rm "$H/.local/questions/read-until"; model 'I cannot help'; eq "no list from the model: exit 3" "$(rc "$QS" check)" 3; check "then the time does not move" no test -e "$H/.local/questions/read-until"
model "Here: [{\"id\": \"$q\", \"turn\": $green, \"quote\": \"A GREEN one\", \"verdict\": \"answered\", \"answer\": \"Green\"}, {\"id\": \"$q2\", \"turn\": $round, \"quote\": \"brush\", \"verdict\": \"answered\", \"answer\": \"Round\"}, {\"id\": \"1-2\", \"turn\": 0, \"quote\": \"green\"}]"
"$QS" check > "$T/out/o"; check "a proven quote is marked" grep -q "^ANSWERED? $q " "$T/out/o"; check "with its source" grep -q "source: chat:s-mine@$NOW" "$T/out/o"
check "words of the asked question are no answer" no grep -q "$q2" "$T/out/o"
check "the question stays open, with the mark" sh -c '"$1" list | grep "^$2 " | grep -q "maybe answered"' _ "$QS" "$q"
check "the mark stands in the file" grep -q 'maybe answered\*\*.*A GREEN one' "$F"
check "the count line says so" sh -c '"$1" count | grep -q "1 maybe answered already"' _ "$QS"
model "[{\"id\": \"$q2\", \"turn\": $round, \"quote\": \"Round\", \"verdict\": \"answered\", \"answer\": \"Round\"}, {\"id\": \"$q\", \"turn\": $green, \"quote\": \"green\", \"verdict\": \"answered\", \"answer\": \"Green\"}]"
"$QS" check --days 7 --model big > "$T/out/o"; check "the weekly look counts what the hourly one missed" grep -q "1 marked, 0 thrown away, 1 missed by the hourly check" "$T/out/o"
jq -c --arg q "$q" 'select(.id == $q) | .at = "2026-01-01T00:00:00Z" | .quote = "an older word"' "$H/.local/questions/marks.jsonl" | head -1 > "$T/older"; cat "$T/older" >> "$H/.local/questions/marks.jsonl"
check "an older turn found later does not hide the newer one" sh -c '"$1" list | grep "^$2 " | grep -q "A GREEN one"' _ "$QS" "$q"
"$QS" dismiss "$q2" >/dev/null; check "dismiss takes the mark off" sh -c '! "$1" list | grep "^$2 " | grep -q "maybe answered"' _ "$QS" "$q2"
"$QS" check --days 7 > "$T/out/o"; check "and it does not come back" grep -q " 0 marked" "$T/out/o"
eq "dismiss without a mark" "$(rc "$QS" dismiss "$q2")" 2
chat s-word "$H" '"Round!" as $x | '"$typed"; "$QS" check --days 7 >/dev/null; w=$(turn "Round!")
rm "$H/.local/questions/read-until"; model "[{\"id\": \"$q2\", \"turn\": $w, \"quote\": \"Round\", \"verdict\": \"answered\", \"answer\": \"?\"}]"; "$QS" check > "$T/out/o"; check "one typed word is never clear" grep -q "^UNCLEAR $q2" "$T/out/o"

# ---------------------------------------------------------------- an answer with its chat turn
eq "chat: needs a quote" "$(rc "$HL" answer "$q" --text Green --source "chat:s-mine@$NOW" --work)" 2
eq "chat: words that were not said" "$(rc "$HL" answer "$q" --text Red --source "chat:s-mine@$NOW" --quote "paint it red" --work)" 3
eq "chat: words deep in a brief that opened the session" "$(rc "$HL" answer "$q" --text Purple --source "chat:s-brief@$NOW" --quote "wants purple paint" --work)" 3
eq "chat: another time" "$(rc "$HL" answer "$q" --text Green --source "chat:s-mine@2020-01-01T00:00:00Z" --quote "a green one" --work)" 3
eq "chat: an agent's words" "$(rc "$HL" answer "$q" --text Blue --source "chat:s-mine@$NOW" --quote "ASSISTANT blue" --work)" 3
eq "chat: the owner's words" "$(rc "$HL" answer "$q" --text Green --source "chat:s-mine@$NOW" --quote "a green one" --work)" 0
eq "the answer has the time of that turn" "$(gh api "$R/issues/$n/comments" --jq '[.[] | select(.body | test("kind=answered"))][0].body | capture("said=(?<s>[^ ]+)").s')" "$NOW"
check "an answered question has no mark" sh -c '! "$1" list | grep "^$2 " | grep -q "maybe answered"' _ "$QS" "$q"

# ---------------------------------------------------------------- Codex records
mkdir -p "$T/chats/2026"; rm -f "$T/chats/p/"*; rm "$H/.local/questions/read-until"; model '[]'
jq -cn --arg t "$NOW" --arg cwd "$H" '{type: "session_meta", payload: {cwd: $cwd}}, {type: "response_item", payload: {type: "message", role: "user", content: [{type: "input_text", text: "typed in codex"}]}},
  ({type: "frame", channels: {voice_transcript: {role: "user", text: "A flat "}}}, {type: "frame", channels: {voice_transcript: {role: "user", text: "brush."}}}, {type: "frame", channels: {voice_transcript: {role: "assistant", text: "Noted."}}} | {type: "realtime_item", payload: .}) | {timestamp: $t} + .' > "$T/chats/2026/rollout-x.jsonl"
"$QS" check >/dev/null; check "Codex: typed words and a voice turn in pieces, joined" sh -c 'grep -q "typed in codex" "$1" && grep -q "A flat brush\." "$1" && ! grep -q Noted "$1"' _ "$T/out/prompt"
piece() { jq -cn --arg t "$1" --arg x "$2" '{timestamp: $t, type: "realtime_item", payload: {type: "frame", channels: {voice_transcript: {role: "user", text: $x}}}}'; }
{ jq -cn --arg t "$NOW" --arg cwd "$H" '{timestamp: $t, type: "session_meta", payload: {cwd: $cwd}}'; piece "$NOW" "I think about it, "; } > "$T/chats/2026/rollout-y.jsonl"
"$QS" check >/dev/null; sleep 1.1; piece "$(at 0)" "make it round." >> "$T/chats/2026/rollout-y.jsonl"; sleep 1.1; "$QS" check >/dev/null
check "a voice turn that went on after a check is read again, whole" grep -q "I think about it, make it round\." "$T/out/prompt"
check "the start report names the file" sh -c 'echo "{}" | "$1/scripts/hooks/session-start" 2>/dev/null | grep -q "QUESTIONS.md"' _ "$H"
touch -t 202601010000 "$H/.local/questions/read-until"; check "and a check that is overdue" sh -c 'echo "{}" | "$1/scripts/hooks/session-start" 2>/dev/null | grep -q "Question check: not run"' _ "$H"

echo "question-file: $PASS passed, $FAILN failed"
[ "$FAILN" = 0 ]
