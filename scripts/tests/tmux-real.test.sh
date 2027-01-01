#!/bin/bash
# A real tmux run of scripts/term/term.sh with term.backend=tmux: no fake backend. CI runs it on Linux, where it
# also covers pts/N ttys and the /proc readers. It uses a tmux server of its own (TMUX_TMPDIR), never the user's, and a
# stand-in "claude" that only waits; it ends that server at the end. Skipped (exit 0, says why) without tmux or cc.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd -P)
TERM_SH="$ROOT/scripts/term/term.sh"
command -v tmux >/dev/null 2>&1 || { echo "tmux-real: skipped (no tmux)"; exit 0; }
mkdir -p "$ROOT/.local"
T=$(mktemp -d "$ROOT/.local/tmux-real-test.XXXXXX") || exit 1
# a socket's path may have about 100 characters, so it never lies under the repository's own path
TMUX_TMPDIR=$(mktemp -d "$(cd /tmp && pwd -P)/tmux-real.XXXXXX") || exit 1
export TMUX_TMPDIR; unset TMUX
trap 'tmux kill-server 2>/dev/null; rm -rf "$T" "$TMUX_TMPDIR"' EXIT

# the stand-in: a tiny program named claude that waits, as a Claude Code session does. A real binary, not a script:
# a script's process shows its interpreter (/bin/sh .../claude), and term.sh finds the session by the name claude.
command -v cc >/dev/null 2>&1 || { echo "tmux-real: skipped (no C compiler for the stand-in)"; exit 0; }
mkdir -p "$T/bin"
printf '#include <unistd.h>\nint main(void) { for (;;) pause(); }\n' > "$T/claude.c"
cc -o "$T/bin/claude" "$T/claude.c" 2>"$T/cc.err" || { echo "tmux-real: skipped (the stand-in did not build)"; exit 0; }

PASS=0; FAIL=0
check() { local n=$1; shift; if "$@" >>"$T/check.log" 2>&1; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "FAIL: $n" >&2; fi; }

export HOME_ROOT="$T/home" XDG_CONFIG_HOME="$T/xdg" PATH="$T/bin:$PATH" SHELL=/bin/sh
export TERM_SH_POLL=0.2 TERM_SH_SETTLE=0 TERM_SH_OPEN_WAIT=20 TERM_SH_NAME_WAIT=0
unset TERM_SH_BACKEND TERM_SH_MACHINE_CONF CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR CODEX_THREAD_ID
W1="$T/work/g1"; W2="$T/work/g2"; mkdir -p "$HOME_ROOT/.local" "$W1" "$W2" "$T/sessions"
printf '%s\n' repo=test/home labels.needs_owner=needs-test > "$HOME_ROOT/home.config"
printf '%s\n' terminal_helpers=on term.backend=tmux "launch.command=$T/bin/claude" term.max_workers=10 term.min_free_pct=0 \
  term.close_on_read=off "term.sessions_dirs=$T/sessions" term.groups=g1,g2 "term.group.g1.cwd=$W1" "term.group.g2.cwd=$W2" \
  "term.group.g1.title=Group One" "term.group.g2.title=Group Two" > "$HOME_ROOT/.local/config"

ts() { /bin/bash "$TERM_SH" "$@"; }
a=$(ts open "$W1" 2>>"$T/open.err"); b=$(ts open "$W1" 2>>"$T/open.err"); c=$(ts open "$W2" 2>>"$T/open.err")
check "the first opened" [ -n "$a" ]
check "the second opened" [ -n "$b" ]
check "the third opened" [ -n "$c" ]
check "a place is one tmux session: Group-One has two windows" [ "$(tmux list-windows -t '=Group-One' 2>/dev/null | wc -l | tr -d ' ')" = 2 ]
check "the other place has its own: Group-Two has one window" [ "$(tmux list-windows -t '=Group-Two' 2>/dev/null | wc -l | tr -d ' ')" = 1 ]
tty_a=$(printf '%s' "$a" | awk '{ print $2 }'); pid_a=$(printf '%s' "$a" | awk '{ print $3 }')
check "the tty is a terminal name term.sh accepts (ttysN or pts/N)" sh -c "printf '%s\n' '$tty_a' | grep -Eq '^(tty[A-Za-z0-9]+|pts/[0-9]+)\$'"
check "the found PID is the stand-in on that tty" [ "$(ps -o comm= -p "$pid_a" | sed 's#.*/##')" = claude ]
s1=$(tmux display-message -p -t '=Group-One:' '#{session_id}' 2>/dev/null); s2=$(tmux display-message -p -t '=Group-Two:' '#{session_id}' 2>/dev/null)
check "the registry records each tab's window as its place's tmux session" \
  [ "$(jq -r '[.[] | .window] | sort | join(",")' "$HOME_ROOT/.local/registry.json")" = "$(printf 'tmux:%s\n' "$s1" "$s1" "$s2" | sort | paste -sd, -)" ]
check "survey lists the tab by its tty" sh -c "/bin/bash '$TERM_SH' survey --json 2>/dev/null | grep -q '\"$tty_a\"'"
check "state reads the tab" sh -c "/bin/bash '$TERM_SH' state '$tty_a' >/dev/null 2>&1; [ \$? -ne 2 ]"
check "survey reads the session's folder (lsof, else /proc)" sh -c "/bin/bash '$TERM_SH' survey --json 2>/dev/null | grep -q '$(cd "$W1" && pwd -P)'"

# a tab opened by hand: --adopt takes its tty (pts/N on Linux). The stand-in shows no Claude Code screen, so close may still
# refuse, but never because of the tty's name
h=$(tmux new-window -d -t '=Group-Two:' -c "$W2" -P -F '#{pane_tty}' "exec '$T/bin/claude'")
ts close "$h" --adopt >"$T/adopt.out" 2>&1; ts close "${h#/dev/}" --adopt >>"$T/adopt.out" 2>&1
check "--adopt answered for the hand-opened tab" [ -s "$T/adopt.out" ]
check "--adopt accepts the tty, with and without /dev/" sh -c "! grep -qE 'explicit tty|not a tty' '$T/adopt.out'"

[ "$FAIL" -eq 0 ] || { echo "--- adopt"; cat "$T/adopt.out"; echo "--- open.err"; cat "$T/open.err"; echo "--- registry windows"; jq -c "[.[] | .window]" "$HOME_ROOT/.local/registry.json"; } >&2
echo "tmux-real: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
