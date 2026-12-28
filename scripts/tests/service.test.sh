#!/bin/bash
# Tests for service sessions: scripts/service with its hook, and role "service" in scripts/term (fake backend; no real
# tab is touched, nothing is signalled but the stand-in processes this file starts). Exit 0 when all pass.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd -P)
mkdir -p "$ROOT/.local"
T=$(mktemp -d "$ROOT/.local/service-test.XXXXXX") || exit 1
KIDS=""
trap 'for k in $KIDS; do kill "$k" 2>/dev/null; wait "$k" 2>/dev/null; done; rm -rf "${T:?}"' EXIT
unset GH_CONFIG_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR CODEX_THREAD_ID CLAUDE_CODE_REMOTE HOME_ROOT
export PATH="$ROOT/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/gh" HOME_LOG_SETTLE=0 SERVICE_WAKE=0
export TERM_SH_BACKEND=fake TERM_FAKE_DIR="$T/fake" TERM_SH_POLL=0.05 TERM_SH_SETTLE=0 TERM_SH_OPEN_WAIT=15 TERM_SH_EXIT_WAIT=5 TERM_SH_LOCK_TIMEOUT=30
# the machine's layout file (term.conf) is read from here only: a real one on this machine never reaches a test
export XDG_CONFIG_HOME="$T/xdg"; unset TERM_SH_MACHINE_CONF
mkdir -p "$GH_STUB_DIR"
PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); echo "FAIL: $*" >&2; }
check() { local n=$1; shift; if "$@" >>"$T/check.log" 2>&1; then ok; else bad "$n"; fi; }
not() { ! "$@"; }
has() { case "$1" in *"$2"*) return 0 ;; esac; return 1; }

H="$T/home"; mkdir -p "$H/.local" "$H/services" "$T/work"; cp -R "$ROOT/scripts" "$H/"; H=$(cd "$H" && pwd -P)
SVC="$H/scripts/service"; TS="$H/scripts/term/term.sh"; REG="$H/.local/registry.json"; BOX="$H/.local/services"
( cd "$H" && git init -q -b main )
conf() { printf '%s\n' repo=test/home services.dir=services > "$H/home.config"; printf '%s\n' terminal_helpers=on term.max_workers=4 term.layout=tabs "$@" > "$H/.local/config"; }
conf
printf 'function: asks the owner every question\ntools: AskUserQuestion\n\nBrief: ask in bundles.\n' > "$H/services/questions.md"
printf 'function: sends every message\ntools: mcp__chat__(post|reply)\n\nBrief.\n' > "$H/services/sender.md"
printf 'function: keeps the timeline; send it every new fact\n\nBrief.\n' > "$H/services/timeline.md"
A=abcdefab-cdef-4abc-8def-abcdefabcd01; B=abcdefab-cdef-4abc-8def-abcdefabcd02; C=abcdefab-cdef-4abc-8def-abcdefabcd03
D=abcdefab-cdef-4abc-8def-abcdefabcd04; N=abcdefab-cdef-4abc-8def-abcdefabcd09

# a stand-in session: a process named "claude" that runs the commands put into its folder, so scripts see it above them
cat > "$T/agent.sh" <<'E'
d=$1; echo $$ > "$d/pid"
while :; do for f in "$d"/*.cmd; do [ -f "$f" ] || continue; b=${f%.cmd}; mv "$f" "$b.run"; /bin/bash "$b.run" > "$b.out" 2> "$b.err" < "$b.in"; echo $? > "$b.tmp"; mv "$b.tmp" "$b.rc"; done; sleep 0.05; done
E
agent() { # agent <name> <args...>
  mkdir -p "$T/a/$1"; local n=$1 i=0; shift
  ( exec -a claude /bin/bash "$T/agent.sh" "$T/a/$n" "$@" ) & KIDS="$KIDS $!"
  until [ -s "$T/a/$n/pid" ] || [ $i -ge 100 ]; do sleep 0.05; i=$((i + 1)); done
}
K=0
as() { # as <agent> <stdin> <shell text>: run it below that session; OUT, ERR, RC
  local d="$T/a/$1" b i=0; K=$((K + 1)); b="$d/$K"
  printf '%s' "$2" > "$b.in"; printf '%s\n' "$3" > "$b.new"; mv "$b.new" "$b.cmd"
  until [ -f "$b.rc" ] || [ $i -ge 600 ]; do sleep 0.05; i=$((i + 1)); done
  OUT=$(cat "$b.out"); ERR=$(cat "$b.err"); RC=$(cat "$b.rc" 2>/dev/null)
}
ev() { jq -nc --arg e "$1" --arg s "$2" --arg t "${3:-}" '{hook_event_name: $e, session_id: $s, tool_name: $t}'; }
tool() { as "$1" "$(ev PreToolUse "$2" "$3")" "'$SVC' hook"; }
start() { as "$1" "$(ev SessionStart "$2")" "'$SVC' hook"; }
stop() { as "$1" "$(ev Stop "$2")" "'$H/scripts/hooks/close-signal'"; }
reg() { printf '%s' "$1" > "$REG"; }
rec() { # rec <sid> <pid> <service> [cwd]
  jq -nc --arg s "$1" --argjson p "$2" --arg v "$3" --arg c "${4:-/x}" '{session_id: $s, tty: "none1", pid: $p, cwd: $c, issue: null, opened: "2026-01-01T00:00:00Z",
    closed: null, role: "service", service: $v, name: $v, tab: "t", match: $s}'; }
pid() { cat "$T/a/$1/pid"; }

agent holder --session-id $A; agent other --session-id $B
reg "[$(rec $A "$(pid holder)" questions)]"

# ---------------------------------------------------------------- told
start other $N
check "start: every service with its function" has "$OUT" "questions (live): asks the owner every question"
check "start: a down one says how to open it" has "$OUT" "--role service --name"
check "start: the reserved tools" has "$OUT" "mcp__chat__(post|reply)"
start holder $A
check "start: the service session is told which one it is" has "$OUT" 'You are the service session "questions"'
check "start: it is not listed to itself" not has "$OUT" "- questions ("
start holder $N
check "start: after /clear (another id, the same process) too" has "$OUT" 'You are the service session "questions"'
printf 'no header here\n' > "$H/services/broken.md"; printf 'function: x\ntools: mcp__(\n\nb\n' > "$H/services/badre.md"
start other $N
check "start: a file without a function is named" has "$OUT" "broken.md: no 'function:' line"
check "start: a bad regex is named" has "$OUT" "badre.md: its 'tools:' is not a valid regex"
tool other $B mcp__x__y; check "guard: a bad regex refuses nothing" [ "$RC" = 0 ]
printf 'tools: mcp__lost__.*\n\nb\n' > "$H/services/broken.md"
tool other $B mcp__lost__x; check "guard: a declaration without a function reserves nothing" [ "$RC" = 0 ]
cp "$H/services/timeline.md" "$H/outside.md"; "$SVC" file ../outside >/dev/null 2>&1; check "file: a name is never a path" [ $? = 2 ]
"$SVC" file broken >/dev/null 2>&1; check "file: a broken declaration is refused" [ $? = 2 ]
rm -f "$H/services/broken.md" "$H/services/badre.md"

# ---------------------------------------------------------------- the guard
tool other $B AskUserQuestion
check "guard: the ask tool elsewhere is refused while its session is live" [ "$RC" = 2 ]
check "guard: and the text holds the command to send it" has "$ERR" "$SVC send questions --text"
tool holder $A AskUserQuestion; check "guard: the service session asks" [ "$RC" = 0 ]
tool holder $N AskUserQuestion; check "guard: also after /clear" [ "$RC" = 0 ]
tool other $B request_user_input; check "guard: Codex's ask tool counts as the ask tool" [ "$RC" = 2 ]
tool other $B Bash; check "guard: another tool passes" [ "$RC" = 0 ]
tool other $B mcp__chat__read; check "guard: an MCP tool nobody reserved passes" [ "$RC" = 0 ]
tool other $B mcp__chat__post; check "guard: a reserved tool is refused while its session is down" [ "$RC" = 2 ]
check "guard: and says how to open it" has "$ERR" "term.sh open $H --role service --name sender"
tool other $B mcp__chat__post_more; check "guard: the regex is on the whole name" [ "$RC" = 0 ]
tool holder $A mcp__chat__post; check "guard: one service may not use another's tool" [ "$RC" = 2 ]
as other "$(ev PreToolUse $B mcp__chat__post)" "'$H/scripts/hooks/codex-pre-tool'"; check "guard: codex-pre-tool refuses too" [ "$RC" = 2 ]
reg "[$(rec $A 999999 questions)]"
agent byhand --resume $C; reg "[$(rec $C 999999 questions)]"
tool byhand $C AskUserQuestion; check "guard: resumed by hand (the recorded process is gone): still the service" [ "$RC" = 0 ]
tool other $B AskUserQuestion; check "guard: resumed by hand counts as live for others" [ "$RC" = 2 ]
agent brief --session-id $D "You replace session $N, opened with --resume $N"; reg "[$(rec $N 999999 questions)]"
tool other $B AskUserQuestion; check "guard: the ask tool passes while its session is down (its id in another's brief is not it)" [ "$RC" = 0 ]
printf 'not json' > "$REG"
tool other $B AskUserQuestion; check "guard: unreadable registry: the ask tool passes" [ "$RC" = 0 ]
tool other $B mcp__chat__post; check "guard: unreadable registry: another reserved tool is refused" [ "$RC" = 2 ]
reg "[$(rec $A "$(pid holder)" questions)]"
for off in terminal_helpers=off launch.command=codex; do
  conf; sed "/^${off%%=*}=/d" "$H/.local/config" > "$T/c"; { cat "$T/c"; echo "$off"; } > "$H/.local/config"
  tool other $B mcp__chat__post; check "off ($off): nothing is refused" [ "$RC" = 0 ]
  start other $B; check "off ($off): the start report says so" has "$OUT" "do not run here"
done
conf
as other "$(ev PreToolUse $B AskUserQuestion)" "CLAUDE_CODE_REMOTE=true '$SVC' hook"; check "off (cloud): nothing is refused" [ "$RC" = 0 ]

# ---------------------------------------------------------------- messages
as other "" "CLAUDE_CODE_SESSION_ID=$B '$SVC' send questions --text 'Which colour?'"
ID=${OUT%% *}
check "send: stored" [ -f "$BOX/questions/$ID.new" ]
check "send: readable by this account only" [ "$(ls -l "$BOX/questions/$ID.new" | cut -c5-10)" = "------" ]
stop other $B; check "stop: a session that waits for an answer ends its turn" [ "$RC" = 0 ]
stop holder $A; check "stop: the service session is continued for a new message" [ "$RC" = 2 ]
stop holder $A; check "stop: once" [ "$RC" = 0 ]
as holder "" "'$SVC' inbox"; check "inbox: prints it" has "$OUT" "Which colour?"
as holder "" "'$SVC' inbox"; check "inbox: again, until it is answered (after a crash too)" has "$OUT" "1 unanswered"
start holder $A; check "start: the count of unanswered messages" has "$OUT" "Unanswered messages: 1"
as other "" "'$SVC' inbox"; check "inbox: only for a service session" [ "$RC" = 3 ]
as other "" "'$SVC' done $ID --text x"; check "done: only for the service session" [ "$RC" = 3 ]
as holder "" "'$SVC' done $ID --text 'Blue, he said'"; check "done: rc 0 while the sender runs" [ "$RC" = 0 ]
stop holder $A; check "stop: the answer is not for the service session" [ "$RC" = 0 ]
stop other $N
check "stop: the sender reads the answer, also after /clear" has "$ERR" "Blue, he said"
check "stop: and goes on" [ "$RC" = 2 ]
stop other $N; check "stop: an answer is read once" [ "$RC" = 0 ]
as holder "" "'$SVC' done $ID --text again"; check "done: an answered message is not answered twice" [ "$RC" = 2 ]
as holder "" "'$SVC' done '../x' --text y"; check "done: an id is never a path" [ "$RC" = 2 ]
as other "" "'$SVC' send questions --text 'A fact'"; ID=${OUT%% *}; as holder "" "'$SVC' done $ID"
check "done: without a text the message is closed" [ -f "$BOX/questions/$ID.done" ]
stop other $B; check "done: and its sender is not told" [ "$RC" = 0 ]
agent gone --session-id $N; as gone "" "'$SVC' send questions --text 'Late?'"; ID=${OUT%% *}; kill "$(pid gone)"; wait "$(pid gone)" 2>/dev/null
as holder "" "'$SVC' done $ID --text 'Yes, late'"; check "done: the sender is gone: exit 5" [ "$RC" = 5 ]
start brief $N; check "start: the resumed sender reads the kept answer" has "$OUT" "Yes, late"
as holder "" "'$SVC' send questions --text x"; check "send: not to itself" [ "$RC" = 2 ]
as other "" "'$SVC' send nobody --text x"; check "send: an undeclared name" [ "$RC" = 2 ]
as other "" "'$SVC' send timeline --text 'A fact'"; check "send: to a down service: kept, with the open command" has "$OUT" "Open it: "

# ---------------------------------------------------------------- when and how a service starts
decl() { local n=$1; shift; { printf 'function: %s work\n' "$n"; printf '%s\n' "$@"; printf '\nDo the %s work.\n\nTwice.\n' "$n"; } > "$H/services/$n.md"; }
plan() { as other "" "TZ=UTC SERVICE_NOW=${2:-} '$SVC' plan"; LINE=$(printf '%s\n' "$OUT" | grep -E "^[A-Z]+ $1( |:|\$)"); }
at() { date -u -d "$1" +%s 2>/dev/null || date -u -j -f '%Y-%m-%d %H:%M:%S' "$1" +%s; }
ran() { mkdir -p "$BOX/$1"; printf '%s %s\n' "$2" "${3:-x}" > "$BOX/$1/started"; }
reg "[$(rec $A "$(pid holder)" questions)]"
plan questions; check "plan: one that is open" [ "$LINE" = "LIVE questions" ]
plan sender; check "plan: without a start line it starts with the home" has "$LINE" "START sender: $H/scripts/term/term.sh open $H --role service --name sender"
decl hand 'start: manual' 'tools: mcp__hand__.*'; decl needed 'start: ask' 'when: a chat has to be answered' 'tools: AskUserQuestion'
plan hand; check "plan: manual waits for the owner's word" has "$LINE" "HAND hand: only when the owner says so: "
plan needed; check "plan: ask names what shows the need" has "$LINE" "ASK needed: when it is needed (a chat has to be answered), ask the owner; on yes: "
start other $B
check "start: a manual one gets no work while it is down" has "$OUT" "- hand (terminal; only on the owner's word): hand work [only it may use: mcp__hand__.*]"
check "start: ask says to ask the owner first" has "$OUT" "- needed (terminal; when it is needed (a chat has to be answered), ask the owner whether to start it)"
tool other $B mcp__hand__x; check "guard: a manual service keeps its tools while it is down" [ "$RC" = 2 ]
check "guard: and the owner is asked to start it" has "$ERR" "ask the owner whether to start it. On yes: $H/scripts/term/term.sh open"
tool other $B AskUserQuestion; check "guard: the ask tool still passes while its session is down" [ "$RC" = 0 ]
reg "[$(rec $A "$(pid holder)" hand)]"
tool other $B mcp__hand__x; check "guard: and while it is open" [ "$RC" = 2 ]
tool holder $A mcp__hand__x; check "guard: it uses them itself" [ "$RC" = 0 ]
plan hand; check "plan: a manual one that is open" [ "$LINE" = "LIVE hand" ]
reg '[]'
as other "" "'$SVC' send hand --text x"; check "send: to a manual one that is down: the owner's word opens it" has "$OUT" "only on the owner's word"

decl sub 'run: subagent'; decl far 'run: cloud' 'start: manual'
as other "" "CLAUDE_CODE_SESSION_ID=$B '$SVC' plan"; check "plan: a subagent: the brief, then the record" has "$OUT" "START sub: start a subagent with the text that $SVC brief sub prints, then run $SVC started sub"
check "plan: a cloud session" has "$OUT" "HAND far: only when the owner says so: start a cloud session with"
as other "" "CLAUDE_CODE_SESSION_ID=$B '$SVC' started sub"; as other "" "CLAUDE_CODE_SESSION_ID=$B '$SVC' plan"
check "plan: started once by this session" has "$OUT" "LIVE sub: this session started it as a subagent"
as other "" "CLAUDE_CODE_SESSION_ID=$C '$SVC' plan"; check "plan: the next session of the home starts it again" has "$OUT" "START sub: "
as other "" "'$SVC' brief sub"; check "brief: the function, the rules and the whole text" [ "$(has "$OUT" "Your function: sub work" && has "$OUT" "$H/CLAUDE.md" && printf '%s\n' "$OUT" | tail -3 | tr '\n' '|')" = "Do the sub work.||Twice.|" ]
check "brief: no header lines" not has "$OUT" "run: subagent"
as other "" "'$SVC' send sub --text x"; check "send: a subagent has no inbox" [ "$RC" = 3 ]
start other $B; check "start: one without a terminal is listed apart" has "$OUT" "- sub (subagent; starts with the home): sub work"
rm -f "$BOX/sub/started"; conf terminal_helpers=off
plan sender; check "no terminal helpers: a terminal one is skipped" has "$LINE" "SKIP sender: a terminal session cannot run here"
plan sub; check "no terminal helpers: a subagent starts" has "$LINE" "START sub: "
start other $B; check "no terminal helpers: the start report names both" [ "$(has "$OUT" "do not run here" && has "$OUT" "- sub (subagent" && echo y)" = y ]
echo services.run=subagent >> "$H/.local/config"
plan timeline; check "services.run: the default for every service" has "$LINE" "START timeline: start a subagent"
plan sender; check "services.run: one with reserved tools needs a terminal" has "$LINE" "BROKEN sender: only a service with 'run: terminal' can have 'tools:'"
sed 's/^services.run=.*/services.run=robot/' "$H/.local/config" > "$T/c"; cp "$T/c" "$H/.local/config"
plan sender; check "services.run: a wrong value is named" has "$LINE" "BROKEN sender: its 'run:'"
conf

NOW=$(at '2026-03-10 12:00:00')
decl often 'start: every 2h' 'run: subagent'; decl daily 'start: daily 09:30' 'run: subagent'
plan often $NOW; check "every: never run: now" has "$LINE" "START often (every 2h): start a subagent"
ran often $((NOW - 7199)); plan often $NOW; check "every: not yet, a time with seconds shown as the next full minute" [ "$LINE" = "NEXT often: 2026-03-10 12:01 (every 2h)" ]
ran often $((NOW - 7200)); plan often $NOW; check "every: due on the second" has "$LINE" "START often"
ran often $((NOW - 900000)); plan often $NOW; check "every: many missed times are one start" [ "$(printf '%s\n' "$LINE" | grep -c START)" = 1 ]
plan daily $NOW; check "daily: never run, its time has passed: now" has "$LINE" "START daily (daily 09:30)"
plan daily "$(at '2026-03-10 09:29:59')"; check "daily: never run, its time is to come" [ "$LINE" = "NEXT daily: 2026-03-10 09:30 (daily 09:30)" ]
ran daily "$(at '2026-03-10 09:30:00')"; plan daily $NOW; check "daily: done today: tomorrow" [ "$LINE" = "NEXT daily: 2026-03-11 09:30 (daily 09:30)" ]
ran daily "$(at '2026-03-08 10:00:00')"; plan daily "$(at '2026-03-10 08:00:00')"; check "daily: yesterday's was missed: now" has "$LINE" "START daily"
ran daily "$(at '2026-03-09 09:31:00')"; plan daily "$(at '2026-03-10 08:00:00')"; check "daily: yesterday's was done: today" [ "$LINE" = "NEXT daily: 2026-03-10 09:30 (daily 09:30)" ]
ran daily "$(at '2026-10-25 08:30:00')"
as other "" "TZ=Europe/Berlin SERVICE_NOW=$(at '2026-10-25 09:00:00') '$SVC' plan"; check "daily: the day the clocks go back" has "$OUT" "NEXT daily: 2026-10-26 09:30"
decl daily 'start: daily 23:30' 'run: subagent'; ran daily "$(at '2026-03-28 22:30:00')"
as other "" "TZ=Europe/Berlin SERVICE_NOW=$(at '2026-03-28 22:45:00') '$SVC' plan"; check "daily: the night before the clocks go forward" has "$OUT" "NEXT daily: 2026-03-29 23:30"
decl daily 'start: daily 02:30' 'run: subagent'; ran daily "$(at '2026-03-29 03:00:00')"
as other "" "TZ=Europe/Berlin SERVICE_NOW=$(at '2026-03-29 04:00:00') '$SVC' plan"; check "daily: a time the clocks skip, done that day: tomorrow" has "$OUT" "NEXT daily: 2026-03-30 02:30"
check "daily: and no error" [ -z "$ERR" ]
ran daily "$(at '2026-03-28 01:30:00')"
as other "" "TZ=Europe/Berlin SERVICE_NOW=$(at '2026-03-29 04:00:00') '$SVC' plan"; check "daily: a time the clocks skip, not done: now" has "$OUT" "START daily"
decl timed 'start: every 1h'; reg "[$(rec abcdefab-cdef-4abc-8def-abcdefabcd05 999999 timed)]"
plan timed "$(at '2026-01-01 00:30:00')"; check "scheduled terminal: its last opening counts" [ "$LINE" = "NEXT timed: 2026-01-01 01:00 (every 1h)" ]
plan timed "$(at '2026-01-01 01:00:00')"; check "scheduled terminal: due: open it" has "$LINE" "term.sh open $H --role service --name timed"
reg "[$(rec $A "$(pid holder)" timed)]"
plan timed "$(at '2026-01-01 01:00:00')"; check "scheduled terminal: due while it is open: a message, not a second one" has "$LINE" "$SVC send timed --text"
for bad in 'start: sometimes' 'start: every 0h' 'start: every 5' 'start: daily 24:00' 'start: daily 9:30' 'run: robot'; do
  decl wrong "$bad"; plan wrong; check "a wrong header is named ($bad)" has "$LINE" "BROKEN wrong: its '${bad%%:*}:'"
done
"$SVC" started wrong >/dev/null 2>&1; check "started: a broken one is refused" [ $? = 2 ]
for n in hand needed sub far often daily timed wrong; do rm -f "$H/services/$n.md"; done; rm -rf "$BOX"

# ---------------------------------------------------------------- nothing declared
printf 'repo=test/home\n' > "$H/home.config"
tool other $B mcp__chat__post; check "not declared: every tool passes, silently" [ "$RC$OUT$ERR" = 0 ]
start other $B; check "not declared: the start hook is silent" [ "$RC$OUT$ERR" = 0 ]
as other "" "'$SVC' plan"; check "not declared: plan says so" [ "$RC" = 2 ]
settings() { HOME_ROOT=$H bash -c 'eval "$(sed -n "/^close_signal_settings()/,/^}/p;/^shq()/p;/^reg_read()/,/^}/p" "$1")"; . "$2/scripts/lib/config"; REG=$3; TERM_SH_DIR=$2/scripts/term; close_signal_settings "$4"' _ "$TS" "$H" "$REG" "$1"; }
hooks_of() { local s q=${2:-'.hooks | keys | join(",")'}; s=$(settings "$1"); eval "set -- $s"; printf '%s' "$2" | jq -r "$q"; }
reg "[$(rec $A 1 x "$H"), $(rec $B 1 x "$T/work")]"
check "not declared: a tab's --settings hold the close-signal hooks only" [ "$(hooks_of $A)" = PostToolUse,Stop,UserPromptSubmit ]
echo term.close_on_read=off >> "$H/.local/config"
check "not declared, close on read off: no --settings" [ -z "$(settings $A)" ]
check "not declared, close on read off: none for a tab in the home" [ -z "$(settings $A)" ]
check "not declared, close on read off: a tab in another folder gets the rules back after a compaction" [ "$(hooks_of $B)" = SessionStart ]
check "that hook runs on a compaction only" [ "$(hooks_of $B '.hooks.SessionStart | map(.matcher) | join(",")')" = compact ]
conf
reg "[$(rec $A 1 x "$H"), $(rec $B 1 x "$T/work")]"
check "declared: a tab in the home gets the guard" [ "$(hooks_of $A)" = PostToolUse,PreToolUse,Stop,UserPromptSubmit ]
check "declared: a tab in another folder is told too" [ "$(hooks_of $B)" = PostToolUse,PreToolUse,SessionStart,Stop,UserPromptSubmit ]
printf 'repo=test/other\n' > "$T/work/home.config"
check "declared: a tab in another home follows that home" [ "$(hooks_of $B)" = PostToolUse,Stop,UserPromptSubmit ]

# ---------------------------------------------------------------- term.sh: one live session per name
ts() { /bin/bash "$TS" "$@"; }
rc_of() { "$@" >"$T/out" 2>"$T/err"; echo $?; }
opens() { ts open "$H" --role service --name "$1"; }
fresh() { TERM_FAKE_DIR=$(mktemp -d "$T/fake.XXXXXX"); mkdir -p "$TERM_FAKE_DIR/gone"; reg '[]'; conf "$@"; }   # a new terminal, an empty registry
crash() { mv "$TERM_FAKE_DIR/tabs/$1" "$TERM_FAKE_DIR/proc/$2" "$TERM_FAKE_DIR/gone/"; }   # crash <tty> <pid>: the tab and the process are gone
live_n() { local n=0 f; for f in "$TERM_FAKE_DIR"/tabs/*/mode; do [ "$(cat "$f" 2>/dev/null)" = claude ] && n=$((n + 1)); done; echo $n; }   # tabs with a session
fresh
check "open: a service session" [ "$(rc_of opens sender)" = 0 ]; read -r S1 Y1 P1 < "$T/out"
check "open: recorded with its service" [ "$(jq -r '.[0] | "\(.role) \(.service) \(.issue)"' "$REG")" = "service sender null" ]
check "open: named after the service and the home" grep -q "sender · " "$TERM_FAKE_DIR/proc/$P1/cmd"
check "open: a second one is refused" [ "$(rc_of opens sender)" = 3 ]
check "open: another service opens" [ "$(rc_of opens timeline)" = 0 ]
check "open: an undeclared name is refused" [ "$(rc_of opens nobody)" = 2 ]
check "open: no issue" [ "$(rc_of ts open "$H" --role service --name sender --issue 4)" = 2 ]
check "open: only in its home" [ "$(rc_of ts open "$T/work" --role service --name sender)" = 2 ]
crash "$Y1" "$P1"
check "replaced: a new session takes the name" [ "$(rc_of opens sender)" = 0 ]; read -r S2 Y2 P2 < "$T/out"
check "replaced: the name sits on one entry" [ "$(jq '[.[] | select(.service == "sender")] | length' "$REG")" = 1 ]
n=$(live_n); ts reopen --lost > "$T/out" 2>&1
check "replaced: reopen --lost does not bring the old one back" [ "$(live_n)" = "$n" ]
check "replaced: resume refuses it" [ "$(rc_of ts resume "$S1")" = 3 ]
crash "$Y2" "$P2"; ts reopen --lost > "$T/out" 2>&1
check "lost: reopen brings the current one back as the service" [ "$(jq -r --arg s "$S2" '.[] | select(.session_id == $s) | "\(.service) \(.closed) \(.pid != null)"' "$REG")" = "sender null true" ]
check "lost: and it holds the name" [ "$(rc_of opens sender)" = 3 ]
fresh; reg "[$(rec $A null sender "$H" | jq -c '.tty = null | .tab = null')]"
check "a killed open does not lock the name for ever" [ "$(rc_of opens sender)" = 0 ]
fresh; W=""; for i in 1 2 3 4 5 6; do ( opens sender > "$T/o$i" 2>&1; echo $? > "$T/rc$i" ) & W="$W $!"; done; wait $W
check "race: six opens at once open one session" [ "$(cat "$T"/rc[1-6] | grep -c '^0$')/$(live_n)" = 1/1 ]
fresh; opens sender > "$T/out" 2>&1; read -r S Y P < "$T/out"; crash "$Y" "$P"
mkdir -p "$TERM_FAKE_DIR/proc/7777"; printf 'claude --resume %s' "$S" > "$TERM_FAKE_DIR/proc/7777/cmd"; printf ttyh1 > "$TERM_FAKE_DIR/proc/7777/tty"
check "resumed by hand in another tab: open is refused" [ "$(rc_of opens sender)" = 3 ]
check "and the text names adopt" grep -q "term.sh adopt ttyh1" "$T/err"
hand() { # hand <tty> <pid> <sid> [caller]: a live tab this home did not open, running that session
  local d="$TERM_FAKE_DIR/tabs/$1"; mkdir -p "$d" "$TERM_FAKE_DIR/proc/$2"; printf 'hand-%s' "$1" > "$d/tab"; printf claude > "$d/mode"; : > "$d/box"; printf '%s' "$2" > "$d/pid"; printf w1 > "$d/window"
  printf 'claude --resume %s' "$3" > "$TERM_FAKE_DIR/proc/$2/cmd"; printf '%s' "$1" > "$TERM_FAKE_DIR/proc/$2/tty"; printf '%s' "$H" > "$TERM_FAKE_DIR/proc/$2/cwd"
}
of() { jq -r --arg s "$1" ".[] | select(.session_id == \$s) | $2" "$REG"; }
fresh; opens sender > "$T/out" 2>&1; read -r S Y P < "$T/out"; crash "$Y" "$P"; hand ttyh2 7801 "$S"; ts reconcile >/dev/null 2>&1
check "adopt: the current one, resumed by hand" has "$(ts adopt ttyh2 2>&1)" "ADOPTED ttyh2"
check "adopt: keeps its service" [ "$(of "$S" '"\(.service) \(.role) \(.pid)"')" = "sender service 7801" ]
check "adopt: and holds the name" [ "$(rc_of opens sender)" = 3 ]
fresh; opens sender > "$T/out" 2>&1; read -r S Y P < "$T/out"; crash "$Y" "$P"; opens sender >/dev/null 2>&1; hand ttyh3 7802 "$S"
check "adopt: a replaced one is skipped" has "$(ts adopt ttyh3 2>&1)" "SKIP ttyh3: it was opened as a service session"
check "adopt: and stays closed" [ "$(of "$S" '"\(.closed != null) \(.service)"')" = "true null" ]
start other "$S"; check "start: a replaced session is told so" has "$OUT" "another one replaced it"
fresh; opens sender > "$T/out" 2>&1; read -r S Y P < "$T/out"; crash "$Y" "$P"; hand ttyh4 7803 "$S"; ts reconcile >/dev/null 2>&1; printf 7803 > "$TERM_FAKE_DIR/self-pid"
check "orchestrator --claim: refused for a service session" [ "$(rc_of ts orchestrator --claim)" = 3 ]
check "orchestrator --claim: and its role stays" [ "$(of "$S" .role)" = service ]
thawed() { # thawed <jq filter on the entry>: thaw_reserve on a registry changed that way -> its exit code
  fresh; opens sender > "$T/out" 2>&1; read -r S Y P < "$T/out"; E=$(of "$S" . | jq -c .); jq -c "map($1)" "$REG" > "$T/r"; cp "$T/r" "$REG"
  HOME_ROOT=$H bash -c '. "$1/scripts/lib/config"; LOCAL_DIR=$1/.local; REG=$LOCAL_DIR/registry.json; LOCK=$REG.lock; LOCK_TIMEOUT=2
    for f in reg_lock reg_unlock reg_write reg_read dir_claim dir_release now_utc note thaw_reserve; do eval "$(sed -n "/^$f()/,/^}/p" "$1/scripts/term/term.sh" "$1/scripts/term/thaw.sh")"; done
    thaw_reserve "$2" "claude --resume x"' _ "$H" "$E" >"$T/err" 2>&1; echo $?
}
check "thaw: a service session comes back" [ "$(thawed '. + {closed: "x"}')" = 0 ]
check "thaw: a replaced one does not" [ "$(thawed '. + {closed: "x", closed_reason: "replaced"} | del(.service)')" = 7 ]
check "thaw: nor one whose entry is gone" [ "$(thawed 'select(false)')" = 7 ]
fresh; opens sender > "$T/out" 2>&1; read -r S Y P < "$T/out"
check "finished: a service session stays open" has "$(ts finished 2>/dev/null)" keep:no-issue
check "close: without an issue" [ "$(rc_of ts close "$Y")" = 0 ]
( ts resume "$S" >"$T/o1" 2>&1; echo $? > "$T/rc1" ) & w1=$!; ( ts resume "$S" >"$T/o2" 2>&1; echo $? > "$T/rc2" ) & w2=$!; wait $w1 $w2
check "race: two resumes at once open one tab ($(cat "$T/rc1" "$T/rc2" | tr "\n" " ")tabs $(live_n))" [ "$(cat "$T/rc1" "$T/rc2" | grep -c '^0$')/$(live_n)" = 1/1 ]
lay() { HOME_ROOT=$H bash -c '. "$1/scripts/lib/config"; LOCAL_DIR=$1/.local; eval "$(sed -n "/^MACHINE_CONF=/p;/^machine_on()/p;/^placement_key()/p;/^local_cfg()/,/^}/p" "$1/scripts/term/term.sh" "$1/scripts/term/sessions.sh"; sed -n "/^layout_of()/,/^}/p" "$1/scripts/term/sessions.sh")"; layout_of service ""' _ "$H"; }
check "layout: two service sessions share a tab by default" [ "$(lay)" = "grid 2 1" ]
conf term.role.service.layout=tabs; check "layout: the home's own setting wins" [ "$(lay)" = tabs ]

echo "service: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
