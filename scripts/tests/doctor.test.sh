#!/usr/bin/env bash
# Tests of scripts/doctor. No network: gh is the stub.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/doctor-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/gh"
for t in gitleaks codex claude tmux; do printf '#!/bin/sh\nexit 0\n' > "$T/bin/$t"; chmod +x "$T/bin/$t"; done
export PATH="$SRC/scripts/tests/stubs:$T/bin:$PATH" GH_STUB_DIR="$T/gh" XDG_CONFIG_HOME="$T/xdg"
unset CLAUDE_CODE_SESSION_ID CODEX_THREAD_ID GH_CONFIG_DIR HOME_ROOT HOME_REPO TERM_SH_BACKEND
PASS=0; FAILN=0
bad() { FAILN=$((FAILN + 1)); echo "FAIL: $*"; grep -v '^OK' "$T/out" | sed 's/^/    /'; }
run() { "$H/scripts/doctor" "$@" > "$T/out" 2>&1; RC=$?; }
want() { # want <description> <exit> <regex on one line of the output>
  if [ "$RC" = "$2" ] && grep -qE -- "$3" "$T/out"; then PASS=$((PASS + 1)); else bad "$1 (exit $RC, want $2 and /$3/)"; fi
}
not() { if grep -qE -- "$2" "$T/out"; then bad "$1 (/$2/ is there)"; else PASS=$((PASS + 1)); fi; }
same() { if cmp -s "$2" "$3"; then PASS=$((PASS + 1)); else bad "$1"; fi; }
conf() { printf 'repo=test/home\n%s\n' "$1" > "$H/home.config"; }
state() { ( cd "$H" && find . -path ./.git/index -prune -o -type f -print0 | sort -z | xargs -0 cksum; git config --local --list ); }

H="$T/home"; mkdir -p "$H/.local" "$H/.claude/skills" "$H/.agents"
cp -R "$SRC/scripts" "$SRC/templates" "$SRC/.githooks" "$SRC/.codex" "$H/"; cp "$SRC/CLAUDE.md" "$H/"
cp "$SRC/templates/settings.json" "$H/.claude/settings.json"; cp "$SRC/templates/gitignore" "$H/.gitignore"
ln -s CLAUDE.md "$H/AGENTS.md"; ln -s ../.claude/skills "$H/.agents/skills"
git -C "$H" init -q -b main; git -C "$H" config core.hooksPath .githooks

run; want "no home.config" 2 'not a home yet'
conf ""; "$H/scripts/labels" >/dev/null 2>&1

state > "$T/before"; run; state > "$T/after"
want "a good home passes" 0 '^doctor: [0-9]+ ok, 0 warnings, 0 failures$'
want "a good home: the guards are wired" 0 '^OK hooks: Claude Code runs the guards'
want "a good home: labels" 0 '^OK github: every label'
same "it changes nothing" "$T/before" "$T/after"
run --quiet; want "--quiet: the count" 0 '^doctor: '; not "--quiet: no OK line" '^OK '
run --nope; want "an unknown option" 2 '^usage'

# hooks
jq 'del(.hooks.PreToolUse[] | select(.matcher == "Bash"))' "$SRC/templates/settings.json" > "$H/.claude/settings.json"
run; want "a missing guard" 1 '^FAIL hooks: .*does not run scripts/hooks/bash-guard on PreToolUse of Bash'
want "a missing guard: its fix" 1 '^  fix: copy that entry'
jq 'del(.hooks.PreToolUse[] | select(.hooks[0].command | contains("scripts/service")))' "$SRC/templates/settings.json" > "$H/.claude/settings.json"
run; want "no service sessions: their hook is optional" 0 '^OK hooks: Claude Code'
conf services.dir=services; run; want "service sessions: their hook is needed" 1 'does not run scripts/service on PreToolUse'
conf ""
sed 's/"matcher": "Bash"/"matcher": "Read"/' "$SRC/templates/settings.json" > "$H/.claude/settings.json"
run; want "a guard on the wrong tool" 1 '^FAIL hooks: .*bash-guard on PreToolUse of Bash'
sed 's/"Write|Edit|MultiEdit"/"Write"/' "$SRC/templates/settings.json" > "$H/.claude/settings.json"
run; want "a guard on fewer tools" 1 'sensitive-guard on PreToolUse of Edit'
sed 's/"matcher": "Bash"/"matcher": "Bash|Read"/; s/"Write|Edit|MultiEdit"/"*"/' "$SRC/templates/settings.json" > "$H/.claude/settings.json"
run; want "a guard on more tools" 0 '^OK hooks: Claude Code'
jq '. + {disableAllHooks: true}' "$SRC/templates/settings.json" > "$H/.claude/settings.json"
run; want "all hooks off" 1 '^FAIL hooks: .*disableAllHooks'
echo '{' > "$H/.claude/settings.json"; run; want "broken settings" 1 '^FAIL hooks: .*not valid JSON'
cp "$SRC/templates/settings.json" "$H/.claude/settings.json"
chmod -x "$H/scripts/hooks/bash-guard"; run; want "a hook that cannot run" 1 '^FAIL hooks: scripts/hooks/bash-guard is missing or not executable'
chmod +x "$H/scripts/hooks/bash-guard"
git -C "$H" config --unset core.hooksPath; run; want "no commit check" 1 '^FAIL hooks: git does not run'
git -C "$H" config core.hooksPath .githooks

# home
rm "$H/AGENTS.md"; cp "$H/CLAUDE.md" "$H/AGENTS.md"; run; want "AGENTS.md is a copy" 1 '^FAIL home: AGENTS.md is not a link'
rm "$H/AGENTS.md"; ln -s CLAUDE.md "$H/AGENTS.md"
: > "$H/.gitignore"; run; want ".local/ is not ignored" 1 '^FAIL home: git does not ignore'
cp "$SRC/templates/gitignore" "$H/.gitignore"
echo '[' > "$H/.local/registry.json"; run; want "a broken registry" 1 '^FAIL home: .local/registry.json'; rm "$H/.local/registry.json"

# github
GH_STUB_FAIL_MATCH='api user' run; want "no login" 1 '^FAIL github: not logged in'; want "no login: the rest still runs" 1 '^OK terminal'
GH_STUB_FAIL_MATCH='repos/test/home --jq' run; want "no access" 1 '^FAIL github: owner cannot read test/home'
GH_STUB_FAIL_MATCH='labels' run; want "labels unread are no missing labels" 0 '^WARN github: the labels'
conf labels.needs_owner=ask-me; run; want "a missing label" 1 '^FAIL github: missing labels: ask-me$'; conf ""

# terminal
echo terminal_helpers=on > "$H/.local/config"; echo term.backend=tmux >> "$H/.local/config"
run; want "tmux" 0 '^OK terminal: tabs open in tmux'
sed -i.bak 's/backend=tmux/backend=none/' "$H/.local/config"; run; want "no terminal" 1 '^FAIL terminal: the helpers are on and no terminal'
printf 'terminal_helpers=on\nterm.backend=tmux\nlaunch.command=no-such-agent\n' > "$H/.local/config"
run; want "no agent" 1 '^FAIL terminal: launch.command is no-such-agent'
sed -i.bak 's/no-such-agent/codex/' "$H/.local/config"; run; want "the helpers cannot open Codex" 1 '^FAIL terminal: launch.command is codex'; rm -f "$H/.local/config" "$H/.local/config.bak"

# related homes
mkdir -p "$T/club"; conf "homes.club.repo=test/club"; run; want "a home without a folder" 0 '^WARN homes: club has no folder'
conf "homes.club.repo=test/club
homes.club.path=$T/club"; run; want "a folder that is no home" 1 '^FAIL homes: the folder of club'
echo repo=test/club > "$T/club/home.config"; run; want "a home that is here" 0 '^OK homes: club is here'

echo "doctor: $PASS passed, $FAILN failed"
[ "$FAILN" = 0 ]
