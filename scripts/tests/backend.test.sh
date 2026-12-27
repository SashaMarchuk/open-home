#!/bin/bash
# Tests for the terminal choice of scripts/term/term.sh (term.backend: iterm2, tmux, none), tmux placement by place, and
# Linux tty names (pts/N), against the fake backend. No real tab is touched, nothing is signalled. Exit 0 when all pass.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd -P)
TERM_SH="$ROOT/scripts/term/term.sh"
mkdir -p "$ROOT/.local"
T=$(mktemp -d "$ROOT/.local/backend-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT

PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); echo "FAIL: $*" >&2; }
check() { local name=$1; shift; if "$@" >>"$T/check.log" 2>&1; then ok; else bad "$name"; fi; }
not() { ! "$@"; }

export HOME_ROOT="$T/home" TERM_SH_BACKEND=fake TERM_FAKE_DIR="$T/fake" XDG_CONFIG_HOME="$T/xdg"
export TERM_SH_POLL=0.05 TERM_SH_SETTLE=0 TERM_SH_OPEN_WAIT=1 TERM_SH_EXIT_WAIT=1 TERM_SH_LOCK_TIMEOUT=1 TERM_SH_NAME_WAIT=0
export TERM_SH_HOME_LOG="$ROOT/scripts/home-log" HOME_LOG_SETTLE=0
export PATH="$ROOT/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/ghstore"
unset GH_CONFIG_DIR CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR CODEX_THREAD_ID GH_STUB_FAIL_MATCH TERM_SH_MACHINE_CONF
mkdir -p "$HOME_ROOT/.local"
printf '%s\n' repo=test/home labels.needs_owner=needs-test > "$HOME_ROOT/home.config"
W1="$T/work/g1"; W2="$T/work/g2"; mkdir -p "$W1" "$W2"

ts() { /bin/bash "$TERM_SH" "$@"; }
rc_of() { "$@" >"$T/out" 2>"$T/err"; echo $?; }
config() {
  printf '%s\n' terminal_helpers=on term.max_workers=20 term.min_free_pct=0 term.close_on_read=off \
    "term.sessions_dirs=$TERM_FAKE_DIR/profiles/*/sessions" term.groups=g1,g2 "term.group.g1.cwd=$W1" "term.group.g2.cwd=$W2" \
    "term.group.g1.title=Group One" term.group.g2.title=S\&F term.role.orchestrator.window=Orchestrators "$@" > "$HOME_ROOT/.local/config"
}
reset() { rm -rf "$TERM_FAKE_DIR" "$HOME_ROOT/.local/registry.json" "$HOME_ROOT/.local/windows.json"; mkdir -p "$TERM_FAKE_DIR"; config "$@"; }
win_of() { cat "$TERM_FAKE_DIR/tabs/$1/window"; }
opened() { ts open "$@" 2>>"$T/open.err" | awk '{ print $2 }'; }

# ---------------------------------------------------------------- term.backend=tmux: one tmux session per place
reset term.backend=tmux
a=$(opened "$W1" --issue 1); b=$(opened "$W1" --issue 2); c=$(opened "$W2" --issue 3)
check "tmux: a session opens in its place's tmux session, named after its window" [ "$(win_of "$a")" = "tmux:Group-One" ]
check "tmux: the next one of that place joins the same session" [ "$(win_of "$b")" = "tmux:Group-One" ]
check "tmux: another place has its own session; a name keeps letters, digits, - and _ only" [ "$(win_of "$c")" = "tmux:S-F" ]
o=$(opened "$HOME_ROOT" --role orchestrator)
check "tmux: an orchestrator goes to the orchestrators' session" [ "$(win_of "$o")" = "tmux:Orchestrators" ]
check "tmux: open says how to attach" grep -q "tmux attach -t '=Group-One'" "$T/open.err"
check "tmux: the registry records the place's session as the window" [ "$(jq -r '.[0].window' "$HOME_ROOT/.local/registry.json")" = "tmux:Group-One" ]
# a title in other letters (here Cyrillic, from its bytes) has no letter a tmux name may keep: the place's key names it
cp "$HOME_ROOT/.local/config" "$T/config.keep"
{ grep -v '^term.group.g2.title=' "$T/config.keep"; printf 'term.group.g2.title=\320\234\320\260\321\200\320\270\320\275\320\260\n'; } > "$HOME_ROOT/.local/config"
check "tmux: a window named in other letters gives a session named by the place's key" [ "$(win_of "$(opened "$W2" --issue 9)")" = "tmux:g2" ]
cp "$T/config.keep" "$HOME_ROOT/.local/config"
check "tmux: --tmux still opens a detached session of its own" [ "$(win_of "$(opened "$W1" --issue 4 --tmux)")" != "tmux:Group-One" ]

# a parked session comes back in its place's tmux session, a Codex one too (it has no grid, so it takes a path of its own)
C1=00000000-0000-4000-8000-0000000000c1
parked_codex() { # parked_codex: a closed Codex entry of group g1, as park leaves it
  jq -n --arg s "$C1" --arg d "$W1" '[{session_id: $s, kind: "codex", tty: "ttyold", tab: "old", pid: 1, cwd: $d, issue: null,
    resume: ("cd " + $d + " && codex resume " + $s), opened: "2026-01-01T00:00:00Z", closed: "2026-01-01T01:00:00Z", parked: true,
    role: "worker", match: $s, group: "g1", group_from: "cwd", window: "w1"}]' > "$HOME_ROOT/.local/registry.json"
}
reset term.backend=tmux; parked_codex
check "tmux: a parked Codex session resumes in its place's tmux session" [ "$(win_of "$(ts resume "$C1" --silent 2>>"$T/open.err" | awk '{ print $2 }')")" = "tmux:Group-One" ]
reset term.backend=iterm2; parked_codex
rt=$(ts resume "$C1" --silent 2>>"$T/open.err" | awk '{ print $2 }')
check "iTerm2: a parked Codex session still resumes in a terminal window" [ -n "$rt" ]
check "iTerm2: a parked Codex session still resumes in a terminal window (2)" sh -c "case '$(win_of "$rt")' in tmux:*) exit 1 ;; esac"

# ---------------------------------------------------------------- term.backend=none: one clear line, nothing opened
reset term.backend=none
check "none: open refuses with exit 3" [ "$(rc_of ts open "$W1" --issue 5)" = 3 ]
check "none: it says what to do" grep -q "install tmux" "$T/err"
check "none: nothing was opened" [ -z "$(ls "$TERM_FAKE_DIR/tabs" 2>/dev/null)" ]
reset term.backend=kitty
check "an unknown term.backend is noted, the terminal is detected" [ -n "$(opened "$W1" --issue 6)" ]
check "an unknown term.backend is noted, the terminal is detected (2)" grep -q "term.backend 'kitty' is not iterm2, tmux or none" "$T/open.err"

# ---------------------------------------------------------------- Linux tty names
reset
check "tty: pts/3 is a tty (state: unknown tab, exit 4, not a usage error)" [ "$(rc_of ts state pts/3)" = 4 ]
check "tty: /dev/pts/3 too" [ "$(rc_of ts state /dev/pts/3)" = 4 ]
check "tty: pts/x is not a tty (exit 2)" [ "$(rc_of ts state pts/x)" = 2 ]
check "tty: ttys003 still is" [ "$(rc_of ts state ttys003)" = 4 ]

echo "backend: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
