#!/bin/bash
# Tests for placement across homes: the machine's layout file (term.conf) and the trust order of a tab's place, with two
# homes on one fake terminal (stubs/term-fake). No real tab is touched, nothing is signalled. Exit 0 when all pass.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd -P)
TERM_SH="$ROOT/scripts/term/term.sh"
mkdir -p "$ROOT/.local"
T=$(mktemp -d "$ROOT/.local/placement-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT

PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); echo "FAIL: $*" >&2; }
check() { local name=$1; shift; if "$@" >>"$T/check.log" 2>&1; then ok; else bad "$name"; fi; }
not() { ! "$@"; }

export TERM_SH_BACKEND=fake TERM_FAKE_DIR="$T/fake" XDG_CONFIG_HOME="$T/xdg"
export TERM_SH_POLL=0.05 TERM_SH_SETTLE=0 TERM_SH_OPEN_WAIT=1 TERM_SH_EXIT_WAIT=1 TERM_SH_LOCK_TIMEOUT=1 TERM_SH_NAME_WAIT=0
export TERM_SH_HOME_LOG="$ROOT/scripts/home-log" HOME_LOG_SETTLE=0
export PATH="$ROOT/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/ghstore"
unset GH_CONFIG_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR CODEX_THREAD_ID GH_STUB_FAIL_MATCH TERM_SH_MACHINE_CONF
MC="$XDG_CONFIG_HOME/open-home/term.conf"

# two homes on one machine: "top" (its own folder is the general group's) and "fam" (in the brands group with "art")
HT="$T/homes/top"; HF="$T/homes/fam"; HA="$T/homes/art"; WX="$T/work/x"; WO="$T/work/other"
mkdir -p "$HT/.local" "$HF/.local" "$HA/.local" "$WX" "$WO"
printf '%s\n' repo=test/top labels.needs_owner=needs-test > "$HT/home.config"
printf '%s\n' repo=test/fam labels.needs_owner=needs-test > "$HF/home.config"
printf '%s\n' repo=test/art labels.needs_owner=needs-test > "$HA/home.config"

at() { local h=$1; shift; HOME_ROOT=$h /bin/bash "$TERM_SH" "$@"; }   # at <home> <verb...>: term.sh as that home runs it
rc_of() { "$@" >"$T/out" 2>"$T/err"; echo $?; }
tabdir() { echo "$TERM_FAKE_DIR/tabs/$1"; }
win_of() { cat "$(tabdir "$1")/window"; }
opened() { local h=$1; shift; at "$h" open "$@" 2>>"$T/open.err" | awk '{ print $2 }'; }
local_config() { # local_config <home> [key=value...]: this machine's own keys of that home (no placement keys)
  printf '%s\n' terminal_helpers=on term.max_workers=20 term.min_free_pct=0 term.close_on_read=off \
    "term.sessions_dirs=$TERM_FAKE_DIR/profiles/*/sessions" "${@:2}" > "$1/.local/config"
}
machine() { # machine [key=value...]: the machine's layout file
  mkdir -p "$(dirname "$MC")"
  printf '%s\n' term.groups=general,brands,x "term.group.general.cwd=$HT" "term.group.brands.cwd=$HF,$HA" \
    "term.group.x.cwd=$WX" term.group.general.title=General term.group.brands.title=Brands term.group.x.title=Ex \
    term.role.orchestrator.window=Orch term.layout=tabs "$@" > "$MC"
}
reset() {
  rm -rf "$TERM_FAKE_DIR" "$GH_STUB_DIR" "$MC" "$HT/.local"/{registry.json,windows.json} "$HF/.local"/{registry.json,windows.json} "$HA/.local"/{registry.json,windows.json}
  mkdir -p "$TERM_FAKE_DIR" "$GH_STUB_DIR"
  local_config "$HT"; local_config "$HF"; local_config "$HA"
}
hand_tab() { # hand_tab <tty> <pid> <cwd> <window> [place tag] [mark]: a live claude tab no home here registered
  local d; d=$(tabdir "$1")
  mkdir -p "$d" "$TERM_FAKE_DIR/proc/$2"
  printf 'hand-%s' "$1" > "$d/tab"; printf claude > "$d/mode"; : > "$d/box"; printf '%s' "$2" > "$d/pid"; printf '%s' "$4" > "$d/window"
  printf 'claude --model opus' > "$TERM_FAKE_DIR/proc/$2/cmd"; printf '%s' "$1" > "$TERM_FAKE_DIR/proc/$2/tty"; printf '%s' "$3" > "$TERM_FAKE_DIR/proc/$2/cwd"
  [ -z "${5:-}" ] || printf '%s' "$5" > "$d/place"
  [ -z "${6:-}" ] || printf '%s' "$6" > "$d/place_by"
}
in_plan() { printf '%s\n' "$1" | grep -qE -- "$2"; }   # in_plan <plan> <regex>
moves() { grep '^MOVE' "$T/out" | sed -E 's/^MOVE ([^ ]+) .* -> ([^ ]+).*$/\1 \2/' | sort; }   # "<tty> <to>" per planned move, whoever plans it

# ---------------------------------------------------------------- the machine's layout file
reset
local_config "$HF" term.groups=mine "term.group.mine.cwd=$HF" term.layout=grid:2x1
check "no machine file: the home's own groups count" [ "$(at "$HF" survey --json 2>/dev/null; HOME_ROOT=$HF bash -c '. '"$ROOT"'/scripts/lib/config; echo ok' )" != "" ]
machine
t=$(opened "$HF" "$HF" --issue 1)
check "machine file: the home's own placement keys are ignored (no group 'mine')" [ "$(cat "$(tabdir "$t")/place")" = brands ]
check "machine file: open says which keys of .local/config are ignored" grep -q "these keys of .local/config are ignored: term.groups, term.group.mine.cwd" "$T/open.err"
check "machine file: --group takes only its groups" [ "$(rc_of at "$HF" open "$HF" --group mine)" = 2 ]
check "machine file: --group takes only its groups (2)" grep -q "unknown group 'mine'" "$T/err"
printf '%s\n' term.names=off >> "$MC"
rm -rf "$TERM_FAKE_DIR/wtitle"; n1=$(opened "$HF" "$HF" --issue 2)
check "machine file: it holds layout keys only (its term.names=off is not read; the window is named)" [ -f "$TERM_FAKE_DIR/wtitle/$(win_of "$n1")" ]
rm -f "$MC"; reset
local_config "$HF" term.groups=mine "term.group.mine.cwd=$HF"
t=$(opened "$HF" "$HF" --issue 1)
check "no machine file: today's behaviour (the home's own group)" [ "$(cat "$(tabdir "$t")/place")" = mine ]

# ---------------------------------------------------------------- t1: a worker of a home with no group of its own folder
# The top orchestrator is in front in the orchestrators' window; no brands window exists yet.
reset; machine
o=$(opened "$HT" "$HT" --role orchestrator)
check "t1: the orchestrator opens in its role's window" [ "$(cat "$(tabdir "$o")/place")" = Orch ]
printf '%s' "$(win_of "$o")" > "$TERM_FAKE_DIR/front-window"
f1=$(opened "$HF" "$HF" --issue 43)
check "t1: the fam worker never opens in the window in front (the orchestrators')" [ "$(win_of "$f1")" != "$(win_of "$o")" ]
check "t1: it is placed in brands, its home's group" [ "$(cat "$(tabdir "$f1")/place")" = brands ]
f2=$(opened "$HF" "$WO" --issue 44)
check "t1: a fam worker in a folder no group names goes to its home's group" [ "$(cat "$(tabdir "$f2")/place")" = brands ]
check "t1: a fam worker in a folder no group names goes to its home's group (2)" [ "$(win_of "$f2")" = "$(win_of "$f1")" ]
check "t1: its registry entry says so" [ "$(jq -r '.[-1].group + " " + .[-1].group_from' "$HF/.local/registry.json")" = "brands home" ]
check "t1: its tag carries the mark, so other homes trust it" [ "$(cat "$(tabdir "$f2")/place_by")" = "explicit:brands" ]
s2=$(at "$HT" survey --json 2>/dev/null | jq -r --arg t "$f2" 'select(.tty == $t) | .place + " " + (.sure | tostring)')
check "t1: another home places that worker in brands too" [ "$s2" = "brands true" ]

# ---------------------------------------------------------------- t2: plain "general" tags of another home decide nothing
# w2 holds three fam tabs tagged "general" by an older term.sh; w3 holds one top worker. A new top worker goes to w3.
reset; machine
hand_tab ttya 901 "$HF" w2 general; hand_tab ttyb 902 "$HF" w2 general; hand_tab ttyc 903 "$HF" w2 general
t3=$(opened "$HT" "$HT" --issue 317)
check "t2: the first top worker opens a window of its own" [ "$(win_of "$t3")" != w2 ]
t4=$(opened "$HT" "$HT" --issue 320)
check "t2: the next top worker joins the general window, not the window with more 'general' tags" [ "$(win_of "$t4")" = "$(win_of "$t3")" ]
check "t2: survey: another home's tab in that home's folder with an old plain tag is not sure (it may be its orchestrator)" [ "$(at "$HT" survey --json 2>/dev/null | jq -r 'select(.tty == "ttya") | .sure')" = false ]

# ---------------------------------------------------------------- trust order of tags
reset; machine
hand_tab ttyd 904 "$WO" w4 x "explicit:x"
hand_tab ttye 905 "$WO" w4 x
hand_tab ttyf 906 "$WO" w4 x "explicit:brands"
hand_tab ttyg 907 "$HT" w1 Orch
hand_tab ttyh 908 "$HT" w1
S=$(at "$HF" survey --json 2>/dev/null)
place() { printf '%s\n' "$S" | jq -r --arg t "$1" 'select(.tty == $t) | (.place // "-") + " " + (.sure | tostring)'; }
check "trust: a tag marked explicit for that place speaks" [ "$(place ttyd)" = "x true" ]
check "trust: a plain tag in a folder no group names decides nothing" [ "$(place ttye | cut -d' ' -f2)" = false ]
check "trust: a mark for another place (an older term.sh changed the tag) decides nothing" [ "$(place ttyf | cut -d' ' -f2)" = false ]
check "trust: a tag naming a role's window speaks" [ "$(place ttyg)" = "Orch true" ]
check "trust: another home's untagged tab in that home's own folder is not sure" [ "$(place ttyh | cut -d' ' -f2)" = false ]

# ---------------------------------------------------------------- T4: every home plans the same moves
# w1: the orchestrators' window (top's orchestrator, fam's orchestrator); w2: brands, but a stray top worker sits there;
# w3: general with two top workers and a misplaced fam worker; w5: an x tab alone in a window of its own.
reset; machine
ot=$(opened "$HT" "$HT" --role orchestrator)
of=$(opened "$HF" "$HF" --role orchestrator)
wa=$(opened "$HT" "$HT" --issue 1); wb=$(opened "$HT" "$HT" --issue 2)
fa=$(opened "$HF" "$HF" --issue 3); fb=$(opened "$HF" "$HF" --issue 4)
check "T4 setup: both orchestrators share one window" [ "$(win_of "$ot")" = "$(win_of "$of")" ]
check "T4 setup: top and fam workers are in two other windows" [ "$(win_of "$wa")" != "$(win_of "$fa")" ]
check "T4 setup: top and fam workers are in two other windows (2)" [ "$(win_of "$wa")" != "$(win_of "$ot")" ]
# a stray: fam's worker fb sits in the general window (the owner moved it by hand)
printf '%s' "$(win_of "$wa")" > "$(tabdir "$fb")/window"
hand_tab ttyx 950 "$WX" "$(win_of "$wa")"
plan_top=$(rc_of at "$HT" regroup --all --dry-run; moves)
plan_fam=$(rc_of at "$HF" regroup --all --dry-run; moves)
plan_art=$(rc_of at "$HA" regroup --all --dry-run; moves)
check "T4: top plans moves" [ -n "$plan_top" ]
check "T4: fam and top plan the same moves" [ "$plan_fam" = "$plan_top" ]
check "T4: a third home with no tab of its own plans the same" [ "$plan_art" = "$plan_top" ]
check "T4: the stray fam worker goes back to the brands window" in_plan "$plan_top" "^$fb $(win_of "$fa")\$"
check "T4: the x tab leaves the general window" in_plan "$plan_top" "^ttyx "
check "T4: no orchestrator moves" not in_plan "$plan_top" "^($ot|$of) "
check "T4: no top worker moves" not in_plan "$plan_top" "^($wa|$wb) "

# ---------------------------------------------------------------- a window is never renamed after another place
reset; machine
fa=$(opened "$HF" "$HF" --issue 3)
check "names: a new brands window is named Brands" [ "$(cat "$TERM_FAKE_DIR/wtitle/$(win_of "$fa")")" = Brands ]
printf '%s' "$(win_of "$fa")" > "$TERM_FAKE_DIR/front-window"
x=$(opened "$HT" "$HT" --issue 5 --group brands)
check "names: an explicit group is marked explicit on its tab" [ "$(cat "$(tabdir "$x")/place")" = brands ]
check "names: an explicit group is marked explicit on its tab (2)" [ "$(cat "$(tabdir "$x")/place_by")" = "explicit:brands" ]
# a top worker misplaced by hand into the brands window: naming it never renames that window General
printf '%s' "$(win_of "$fa")" > "$(tabdir "$(opened "$HT" "$HT" --issue 6)")/window"
rc_of at "$HT" names >/dev/null
check "names: the brands window keeps its name" [ "$(cat "$TERM_FAKE_DIR/wtitle/$(win_of "$fa")")" = Brands ]

# ---------------------------------------------------------------- freeze records follow term.group.<g>.home
reset; machine "term.group.brands.home=self"
fz=$(opened "$HF" "$HF" --issue 7)
rc_of at "$HF" freeze "$fz" --hard >/dev/null
check "freeze record: home=self records in the home that froze it" [ -d "$GH_STUB_DIR/test__fam" ]
check "freeze record: home=self records in the home that froze it (2)" [ ! -d "$GH_STUB_DIR/test__art" ]
reset; machine "term.group.brands.home=test/art"
fz=$(opened "$HF" "$HF" --issue 8)
rc_of at "$HF" freeze "$fz" --hard >/dev/null
check "freeze record: home=<owner>/<repo> records in that repo" [ -d "$GH_STUB_DIR/test__art" ]

# ---------------------------------------------------------------- orchestrators of other homes
# top's orchestrator was adopted (no tag) and sits in the orchestrators' window; the general group covers its folder.
# fam's worker sits in the orchestrators' window by mistake. Every home plans the same: only fam's worker moves.
reset; machine
of=$(opened "$HF" "$HF" --role orchestrator)
hand_tab ttyo 960 "$HT" "$(win_of "$of")"
mkdir -p "$TERM_FAKE_DIR/profiles/w/sessions"
jq -n '{pid: 960, sessionId: "00000000-0000-4000-8000-000000000960", cwd: "'"$HT"'", name: "o", status: "idle"}' > "$TERM_FAKE_DIR/profiles/w/sessions/960.json"
at "$HT" adopt ttyo >/dev/null 2>&1
jq 'map(if .tty == "ttyo" then .role = "orchestrator" else . end)' "$HT/.local/registry.json" > "$T/r.x" && mv "$T/r.x" "$HT/.local/registry.json"
rm -f "$(tabdir ttyo)/place"   # adopt tags nothing: the tab stays untagged
fw=$(opened "$HF" "$HF" --issue 9)
printf '%s' "$(win_of "$of")" > "$(tabdir "$fw")/window"
p1=$(rc_of at "$HT" regroup --all --dry-run; moves); p2=$(rc_of at "$HF" regroup --all --dry-run; moves); p3=$(rc_of at "$HA" regroup --all --dry-run; moves)
check "orchestrators: no home moves the untagged orchestrator of another home" not in_plan "$p1$p2$p3" "^ttyo "
check "orchestrators: the stray worker moves out, the same from every home" in_plan "$p2" "^$fw "
check "orchestrators: the stray worker moves out, the same from every home (2)" [ "$p1" = "$p2" ]
check "orchestrators: the stray worker moves out, the same from every home (3)" [ "$p3" = "$p2" ]

# ---------------------------------------------------------------- a role's window belongs to the role
# one orchestrator and one group worker share a window (a 1-1 tie): the worker leaves, the orchestrator stays; a new
# worker of that group never joins the orchestrators' window
reset; machine
ot=$(opened "$HT" "$HT" --role orchestrator)
xw=$(opened "$HT" "$WX" --issue 10)
printf '%s' "$(win_of "$ot")" > "$(tabdir "$xw")/window"
pr=$(rc_of at "$HT" regroup --dry-run; moves)
check "role window: the group worker leaves it" in_plan "$pr" "^$xw new$"
check "role window: the orchestrator stays" not in_plan "$pr" "^$ot "
x2=$(opened "$HT" "$WX" --issue 11)
check "role window: a new worker of that group opens elsewhere" [ "$(win_of "$x2")" != "$(win_of "$ot")" ]

# ---------------------------------------------------------------- a window of one place comes before a shared one
# w-a: two x tabs, one brands tab, one general tab; w-b: one x tab alone. x goes to its own window w-b.
reset; machine
xa=$(opened "$HT" "$WX" --issue 21); xb=$(opened "$HT" "$WX" --issue 22)
ba=$(opened "$HT" "$HT" --issue 23 --group brands); ga=$(opened "$HT" "$HT" --issue 24)
xc=$(opened "$HT" "$WX" --issue 25)
for t in "$ba" "$ga"; do printf '%s' "$(win_of "$xa")" > "$(tabdir "$t")/window"; done
printf 'wb' > "$(tabdir "$xc")/window"
pm=$(rc_of at "$HT" regroup --dry-run; moves)
check "sole window: the lone x tab keeps its own window" not in_plan "$pm" "^$xc "
check "sole window: the x tabs of the shared window go to it" in_plan "$pm" "^$xa wb$"

# open follows the same rule: a new x tab goes where regroup would put it, not to the window with more x tabs
xn=$(opened "$HT" "$WX" --issue 26)
check "sole window: a new x tab opens in it, though the shared window holds more x tabs" [ "$(win_of "$xn")" = wb ]
check "sole window: another home opens its x tab there too" [ "$(win_of "$(opened "$HF" "$WX" --issue 27)")" = wb ]
pn=$(rc_of at "$HT" regroup --all --dry-run; moves)
check "sole window: regroup leaves the new tab where it opened" not in_plan "$pn" "^$xn "
# one x tab beside one brands tab (nobody's window): regroup sends it to a new window, so open does too
reset; machine
xa=$(opened "$HT" "$WX" --issue 28); ba=$(opened "$HT" "$HT" --issue 29 --group brands)
printf '%s' "$(win_of "$xa")" > "$(tabdir "$ba")/window"
pt=$(rc_of at "$HT" regroup --all --dry-run; moves)
check "shared window nobody owns: regroup sends the x tab to a new one" in_plan "$pt" "^$xa new$"
xn=$(opened "$HT" "$WX" --issue 30)
check "shared window nobody owns: a new x tab opens elsewhere" [ "$(win_of "$xn")" != "$(win_of "$xa")" ]
pt=$(rc_of at "$HT" regroup --all --dry-run; moves)
check "shared window nobody owns: then the first x tab goes to that window" in_plan "$pt" "^$xa $(win_of "$xn")$"

# ---------------------------------------------------------------- an orchestrator with an old plain "general" tag
# top's orchestrator carries a tag from an older term.sh and shares a window with a brands worker: only the worker moves
reset; machine
ot=$(opened "$HT" "$HT" --role orchestrator)
printf general > "$(tabdir "$ot")/place"; rm -f "$(tabdir "$ot")/place_by"
fw=$(opened "$HF" "$HF" --issue 41); printf '%s' "$(win_of "$ot")" > "$(tabdir "$fw")/window"
wg=$(opened "$HT" "$HT" --issue 42)
check "old tag: a worker placed by its folder is marked, so other homes trust it" [ "$(cat "$(tabdir "$wg")/place_by")" = "explicit:general" ]
q1=$(rc_of at "$HT" regroup --all --dry-run; moves); q2=$(rc_of at "$HF" regroup --all --dry-run; moves)
check "old tag: its own home moves only the brands worker" not in_plan "$q1" "^$ot "
check "old tag: another home does not move the orchestrator" not in_plan "$q2" "^$ot "
# its own home's next real regroup writes the right tag; from then on every home plans the same move
printf Orch > "$(tabdir "$ot")/place"
q1=$(rc_of at "$HT" regroup --all --dry-run; moves); q2=$(rc_of at "$HF" regroup --all --dry-run; moves)
check "old tag corrected: another home moves the brands worker" in_plan "$q2" "^$fw "
check "old tag corrected: both homes plan the same" [ "$q1" = "$q2" ]
# a worker's tab, left open, now runs the orchestrator: adopting it corrects the worker's tag; an untagged tab stays untagged
reset; machine
hand_tab ttyq 970 "$HT" w5 general "explicit:general"; hand_tab ttyr 971 "$HT" w6
mkdir -p "$TERM_FAKE_DIR/profiles/w/sessions"
for n in 970 971; do jq -n --argjson n $n --arg c "$HT" '{pid: $n, sessionId: ("00000000-0000-4000-8000-000000000" + ($n | tostring)), cwd: $c, name: "o", status: "idle"}' > "$TERM_FAKE_DIR/profiles/w/sessions/$n.json"; done
printf '970\n' > "$TERM_FAKE_DIR/self-pid"
at "$HT" orchestrator --claim >"$T/claim.out" 2>&1
check "claim: the worker's old tag becomes the orchestrators' window" [ "$(cat "$(tabdir ttyq)/place")" = Orch ]
rm -f "$TERM_FAKE_DIR/self-pid"; at "$HT" adopt ttyr >/dev/null 2>&1
check "adopt: an untagged tab gets no tag" [ ! -s "$(tabdir ttyr)/place" ]
# a plain adopt never changes a tag: this home's orchestrator restarted by hand in its tab, or another home's live tab
printf Orch > "$(tabdir ttyr)/place"
rm -f "$HT/.local/registry.json"; at "$HT" adopt ttyr >/dev/null 2>&1
check "adopt: a right orchestrator tag stays" [ "$(cat "$(tabdir ttyr)/place")" = Orch ]
rm -f "$HF/.local/registry.json"; at "$HF" adopt --all >/dev/null 2>&1
check "adopt --all: another home's orchestrator keeps its tag" [ "$(cat "$(tabdir ttyr)/place")" = Orch ]
# a Codex tab follows the same rule as a Claude one
hand_tab ttys 972 "$HT" w7 general; printf codex > "$TERM_FAKE_DIR/proc/972/cmd"; printf codex > "$(tabdir ttys)/mode"
sq() { at "$1" survey --json 2>/dev/null | jq -r 'select(.tty == "ttys") | .kind + " " + (.sure | tostring)'; }
check "codex: another home's folder with an old plain tag is not sure" [ "$(sq "$HF")" = "codex false" ]
check "codex: its own home knows it by the folder" [ "$(sq "$HT")" = "codex true" ]

# ---------------------------------------------------------------- a failed read never means "no window"
launched_n() { grep -c . "$TERM_FAKE_DIR/launches" 2>/dev/null || true; }
reset; machine
a=$(opened "$HF" "$HF" --issue 1); home_w=$(win_of "$a")
printf 'w77' > "$TERM_FAKE_DIR/front-window"
n=$(launched_n)
for f in tabs-fail tags-fail procs-fail; do
  : > "$TERM_FAKE_DIR/$f"
  check "$f: open stops (exit 4)" [ "$(rc_of at "$HF" open "$HF" --issue 2)" = 4 ]
  check "$f: it says why" grep -q "cannot be read now, so nothing was opened" "$T/err"
  rm -f "$TERM_FAKE_DIR/$f"
done
check "a failed read opens no tab" [ "$(launched_n)" = "$n" ]
echo 2 > "$TERM_FAKE_DIR/tabs-fail-reads"
b=$(opened "$HF" "$HF" --issue 3)
check "two failed reads, then a good one: the tab opens in its window" [ "$(win_of "$b")" = "$home_w" ]
rm -f "$TERM_FAKE_DIR/tabs-fail-reads"
: > "$TERM_FAKE_DIR/tabs-fail"
check "survey --json: a failed read is an error, not an empty list" [ "$(rc_of at "$HF" survey --json)" = 4 ]
check "regroup: a failed read plans nothing" [ "$(rc_of at "$HF" regroup --dry-run)" = 4 ]
rm -f "$TERM_FAKE_DIR/tabs-fail"
s1=$(jq -r --arg t "$b" '.[] | select(.tty == $t) | .session_id' "$HF/.local/registry.json")
rm -rf "$TERM_FAKE_DIR/proc/$(cat "$(tabdir "$b")/pid")"; printf closed > "$(tabdir "$b")/mode"
jq --arg s "$s1" 'map(if .session_id == $s then . + {closed: "x"} else . end)' "$HF/.local/registry.json" > "$T/r" && mv "$T/r" "$HF/.local/registry.json"
: > "$TERM_FAKE_DIR/tabs-fail"
check "resume: a failed read opens nothing (exit 4)" [ "$(rc_of at "$HF" resume "$s1" --silent)" = 4 ]
check "resume: the entry stays closed, so it can be tried again" [ "$(jq -r --arg s "$s1" '.[] | select(.session_id == $s) | .closed' "$HF/.local/registry.json")" = x ]
rm -f "$TERM_FAKE_DIR/tabs-fail"
at "$HF" resume "$s1" --silent >/dev/null 2>&1
c=$(jq -r --arg s "$s1" '.[] | select(.session_id == $s) | .tty' "$HF/.local/registry.json")
check "resume: with a good read it comes back in its window" [ "$(win_of "$c")" = "$home_w" ]

# tabs open and close all the time and every other read fails while open runs: every tab opens in its window
: > "$TERM_FAKE_DIR/tabs-fail-odd"
( i=0; while [ ! -f "$T/stop" ]; do i=$((i + 1)); hand_tab "ttyz$((i % 4))" "$((900 + i % 4))" "$WO" w77; sleep 0.05
    printf closed > "$(tabdir "ttyz$(((i + 2) % 4))")/mode" 2>/dev/null; sleep 0.1; done ) 2>/dev/null &
CH=$!
good=0; wrong=0
for i in 11 12 13 14 15; do
  t=$(opened "$HF" "$HF" --issue $i); [ -n "$t" ] || continue
  if [ "$(win_of "$t")" = "$home_w" ]; then good=$((good + 1)); else wrong=$((wrong + 1)); fi
done
: > "$T/stop"; wait "$CH" 2>/dev/null; rm -f "$TERM_FAKE_DIR/tabs-fail-odd" "$T/stop"
check "busy terminal: no tab in a wrong window (good $good, wrong $wrong)" [ "$wrong" = 0 ]
check "busy terminal: all five open" [ "$good" = 5 ]

# ---------------------------------------------------------------- a tab that was made but could not be read back
tabs_n() { ls "$TERM_FAKE_DIR/tabs" 2>/dev/null | grep -c .; }
reset; machine; : > "$TERM_FAKE_DIR/open-lost"
check "made, not read back: open finds the tab by its session id" [ "$(rc_of at "$HF" open "$HF" --issue 1)" = 0 ]
read -r s t p < "$T/out"
check "made, not read back: one tab, recorded as open" [ "$(tabs_n) $(jq -r --arg s "$s" '.[] | select(.session_id == $s) | "\(.tty) \(.closed) \(.window)"' "$HF/.local/registry.json")" = "1 $t null $(win_of "$t")" ]
: > "$TERM_FAKE_DIR/no-agent"
check "made, not found: exit 5, so reopen does not start it again" [ "$(rc_of at "$HF" open "$HF" --issue 2)" = 5 ]
check "made, not found: it never says that nothing was opened" grep -q "look for session .* before you run this again" "$T/err"
check "made, not found: it does not say 'run it again'" not grep -q "nothing was opened" "$T/err"
rm -f "$TERM_FAKE_DIR/open-lost" "$TERM_FAKE_DIR/no-agent"
# a resumed session is found by the id it was started with, never by one that another session's brief names
at "$HF" open "$HF" --issue 7 >"$T/out" 2>"$T/err"; read -r s t p < "$T/out"
ended() { rm -rf "$TERM_FAKE_DIR/proc/$p"; printf closed > "$(tabdir "$t")/mode"; jq --arg s "$s" 'map(if .session_id == $s then .closed = "2026-01-01T00:00:00Z" else . end)' "$HF/.local/registry.json" > "$T/reg" && cp "$T/reg" "$HF/.local/registry.json"; }
ended; hand_tab ttya1 11 "$WO" w8; printf 'claude --session-id 00000000-0000-4000-8000-000000000001 look at --resume %s' "$s" > "$TERM_FAKE_DIR/proc/11/cmd"
: > "$TERM_FAKE_DIR/open-lost"; check "resume, not read back: exit 0" [ "$(rc_of at "$HF" resume "$s")" = 0 ]; rm -f "$TERM_FAKE_DIR/open-lost"
check "and never the tab whose brief names the session" [ "$(jq -r --arg s "$s" '.[] | select(.session_id == $s) | .tty != "ttya1" and .pid != 11' "$HF/.local/registry.json")" = true ]
read -r s t p < "$T/out"; ended; hand_tab ttya2 12 "$WO" w8; printf 'claude --model opus --resume %s' "$s" > "$TERM_FAKE_DIR/proc/12/cmd"; n=$(tabs_n)
check "resume of a session that runs in another tab: refused" [ "$(rc_of at "$HF" resume "$s") $(tabs_n)" = "3 $n" ]
check "it names that tab" grep -q "runs already (PID 12 on ttya2)" "$T/err"
mkdir -p "$TERM_FAKE_DIR/profiles/p/sessions"; echo '{"pid": 12, "sessionId": "00000000-0000-4000-8000-000000000002", "cwd": "/x", "status": "idle"}' > "$TERM_FAKE_DIR/profiles/p/sessions/12.json"
check "a process that went on under another id does not run it" [ "$(rc_of at "$HF" resume "$s")" = 0 ]
read -r s t p < "$T/out"; ended; hand_tab ttya3 13 "$WO" w8; printf 'claude --model opus' > "$TERM_FAKE_DIR/proc/13/cmd"
jq -n --arg s "$s" '{pid: 13, sessionId: $s, cwd: "/x", status: "idle"}' > "$TERM_FAKE_DIR/profiles/p/sessions/13.json"
local_config "$HF" "term.sessions_dirs=$TERM_FAKE_DIR/profiles/*/sessions"
check "a session started without an id on its command line: refused" [ "$(rc_of at "$HF" resume "$s")" = 3 ]
check "it names that tab too" grep -q "runs already (PID 13 on ttya3)" "$T/err"
rm -rf "$TERM_FAKE_DIR/proc/13"; check "its process gone: it is resumed" [ "$(rc_of at "$HF" resume "$s")" = 0 ]
# launch.env: names that would move every new session are refused, before a worktree or an entry is made
WG="$T/work/repo"; mkdir -p "$WG"; git -C "$WG" init -q; git -C "$WG" -c user.name=t -c user.email=t@localhost commit -q --allow-empty -m one
for v in HOME_ROOT=x HOME=x PATH=/x SHELL=/x CLAUDE_CONFIG_DIR=x CODEX_HOME=x GH_TOKEN=x GH_CONFIG_DIR=x ANTHROPIC_MODEL=x MY_TOKEN=x api_key=x A_SECRET_B=x BASH_ENV=/x ZDOTDIR=/x PROMPT_COMMAND=x OPENAI_BASE_URL=x CLAUDE_CODE_USE_BEDROCK=1 DYLD_INSERT_LIBRARIES=/x MY_TOKENS=abc TAB_A=1,HOME_ROOT=x 'TAB_A=$(id)'; do
  machine "launch.env=$v"; n=$(jq length "$HF/.local/registry.json")
  check "launch.env=$v: refused, no worktree, no entry" [ "$(rc_of at "$HF" open "$WG" --issue 9) $(git -C "$WG" worktree list | grep -c .) $(jq length "$HF/.local/registry.json")" = "3 1 $n" ]
done
check "it names the variable" sh -c 'grep -q "NAME=value" "$1"' _ "$T/err"
machine launch.env=TAB_A=1,HOMEPAGE=x,CLAUDE_CODE_MAX_OUTPUT_TOKENS=64000; check "other names still work" [ "$(rc_of at "$HF" open "$WG" --issue 9)" = 0 ]
machine
# --where only reads: it never starts the command that classifies a folder
printf '#!/bin/bash\necho run >> "%s"\necho x\n' "$T/cls.ran" > "$T/cls"; chmod +x "$T/cls"; rm -f "$T/cls.ran"
local_config "$HF" "term.classify=$T/cls"
at "$HF" open "$WO" --where >"$T/out" 2>"$T/err"
check "--where: term.classify is not run" [ ! -f "$T/cls.ran" ]
check "--where: it says that a real open asks it" grep -q "a real open asks term.classify first" "$T/err"
opened "$HF" "$WO" --issue 3 >/dev/null
check "a real open does run it" [ -f "$T/cls.ran" ]

# ---------------------------------------------------------------- titles, --where, the check after a launch, a home with no groups
reset; machine
a=$(opened "$HF" "$HF" --issue 1); w=$(win_of "$a")
printf 'renamed by hand' > "$TERM_FAKE_DIR/wtitle/$w"; printf 'w77' > "$TERM_FAKE_DIR/front-window"
b=$(opened "$HF" "$HF" --issue 2)
check "a window renamed by hand still gets its tabs" [ "$(win_of "$b")" = "$w" ]
n=$(launched_n)
check "--where: names the window" [ "$(at "$HF" open "$HF" --where 2>/dev/null | cut -d' ' -f1-3)" = "WHERE place=brands window=$w" ]
check "--where: a place with no window" [ "$(at "$HT" open "$WX" --where 2>/dev/null | cut -d' ' -f1-3)" = "WHERE place=x window=new" ]
check "--where: opens nothing" [ "$(launched_n)" = "$n" ]
r=$(at "$HT" open "$WX" --issue 7 2>&1)
check "a new window for a known place: open says so, after the result" [ "$(printf '%s\n' "$r" | head -1 | awk '{ print NF }') $(printf '%s\n' "$r" | grep -c "no window of 'x' was open: its tab opened a new one")" = "3 1" ]
check "a window that is there: nothing to say" not grep -q "no window of" <<<"$(at "$HT" open "$WX" --issue 8 2>&1)"
: > "$T/open.err"; opened "$HF" "$HF" --issue 3 >/dev/null
check "the check after a launch: silent when the window is right" not grep -q "WRONG WINDOW" "$T/open.err"
hand_tab ttyh9 990 "$WX" w50 x explicit:x
printf '#!/bin/bash\nprintf w50 > "$TERM_FAKE_DIR/tabs/$1/window"\n' > "$TERM_FAKE_DIR/on-open"
opened "$HF" "$HF" --issue 4 >/dev/null
check "the check after a launch: names a tab in a wrong window" grep -q "WRONG WINDOW: tab .* opened in window w50, but its place brands belongs in window $w" "$T/open.err"
rm -f "$TERM_FAKE_DIR/on-open"
reset   # no machine file, no groups, no role window
printf 'w77' > "$TERM_FAKE_DIR/front-window"; hand_tab ttyh1 901 "$WO" w77; : > "$T/open.err"
a=$(opened "$HF" "$HF" --issue 1); b=$(opened "$HF" "$HF" --issue 2)
check "no groups: never the window in front" [ "$(win_of "$a")" != w77 ]
check "no groups: the next tab joins the home's own window" [ "$(win_of "$b")" = "$(win_of "$a")" ]
check "no groups: open says so" grep -q "no window group is set for this tab .*own window 'fam'" "$T/open.err"
check "no groups: the result stays the first line when both streams are read" [ "$(at "$HF" open "$HF" --issue 3 2>&1 | head -1 | awk '{ print NF, ($2 ~ /^ttyf/) }')" = "3 1" ]
check "no groups: that window is named after the home" [ "$(cat "$TERM_FAKE_DIR/wtitle/$(win_of "$a")")" = fam ]
# two homes without groups never share a window, though both tag their tabs "general"
: > "$T/open.err"; c=$(opened "$HA" "$HA" --issue 1); d=$(opened "$HA" "$HA" --issue 2); e=$(opened "$HF" "$HF" --issue 4)
check "no groups: another home gets a window of its own" [ "$(win_of "$c")" != "$(win_of "$a")" ]
check "no groups: and its next tab joins that one" [ "$(win_of "$d")" = "$(win_of "$c")" ]
check "no groups: the first home stays in its own" [ "$(win_of "$e")" = "$(win_of "$a")" ]
check "no groups: each window keeps its home's name" [ "$(cat "$TERM_FAKE_DIR/wtitle/$(win_of "$a")") $(cat "$TERM_FAKE_DIR/wtitle/$(win_of "$c")")" = "fam art" ]
check "no groups: no false alarm about the window" not grep -q "WRONG WINDOW" "$T/open.err"
# a home without groups: its resumed Codex tabs share its own window too
reset; printf 'w77' > "$TERM_FAKE_DIR/front-window"; hand_tab ttyh1 901 "$WO" w77
cx() { printf '00000000-0000-4000-8000-0000000000%s' "$1"; }
jq -n --arg a "$(cx 01)" --arg b "$(cx 02)" --arg d "$WX" '[$a, $b] | map({session_id: ., kind: "codex", tty: null, pid: null, tab: null, cwd: $d, issue: null, role: "worker", match: .,
  resume: ("cd \u0027" + $d + "\u0027 && codex resume " + .), opened: "x", closed: "x"})' > "$HF/.local/registry.json"
for i in 01 02; do at "$HF" resume "$(cx $i)" --silent >/dev/null 2>>"$T/open.err"; done
wins=$(jq -r '.[].window' "$HF/.local/registry.json" | sort -u | paste -sd' ' -)
check "no groups, Codex: both resumed tabs are in one window ($wins)" [ "$(jq '[.[] | select(.closed == null and .window != null)] | length' "$HF/.local/registry.json") $(printf '%s' "$wins" | wc -w | tr -d ' ')" = "2 1" ]
check "no groups, Codex: not the window in front" [ "$wins" != w77 ]
check "no groups, Codex: the window is named after the home" [ "$(cat "$TERM_FAKE_DIR/wtitle/$wins")" = fam ]
# with groups, an entry without a recorded group: its folder's group gives the window and the window's name
reset; machine
jq -n --arg a "$(cx 03)" --arg d "$WX" '[{session_id: $a, kind: "codex", tty: null, pid: null, tab: null, cwd: $d, issue: null, role: "worker", match: $a,
  resume: ("cd \u0027" + $d + "\u0027 && codex resume " + $a), opened: "x", closed: "x"}]' > "$HF/.local/registry.json"
at "$HF" resume "$(cx 03)" --silent >/dev/null 2>>"$T/open.err"
w=$(jq -r '.[0].window' "$HF/.local/registry.json")
check "Codex in a group's folder: the window has the group's name" [ "$(cat "$TERM_FAKE_DIR/wtitle/$w")" = Ex ]
b=$(opened "$HT" "$WX" --issue 5)
check "Codex in a group's folder: another home's tab of that group joins it" [ "$(win_of "$b")" = "$w" ]
at "$HF" open "$HF" --issue 6 >/dev/null 2>&1
check "Codex in a group's folder: the name stays" [ "$(cat "$TERM_FAKE_DIR/wtitle/$w")" = Ex ]
reset; a=$(opened "$HF" "$HF" --issue 1)
# the pane to split closed meanwhile: a tab in the window it was in, never in the one in front
raw() { /bin/bash -c 'TERM_SH_LIB=1; . "$0"; c=$(launch_command "cd /tmp && claude"); be_open "$c" "$1"' "$TERM_SH" "$1"; }
check "a split pane that is gone: its window takes the tab" [ "$(HOME_ROOT=$HF raw "split:gone:v:8:$(win_of "$a")" | awk '{ print $3 }')" = "$(win_of "$a")" ]
check "a window that is gone: no tab opens" [ "$(HOME_ROOT=$HF raw w404 >/dev/null 2>&1; echo $?)" != 0 ]

echo "placement: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
