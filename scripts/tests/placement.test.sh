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

echo "placement: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
