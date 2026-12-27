#!/usr/bin/env bash
# Tests of scripts/worktree and of term.sh open with it (fake terminal). No network: origin is a local repository.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/worktree-test.XXXXXX") || exit 1
T=$(cd "$T" && pwd -P); trap 'rm -rf "$T"' EXIT
export GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1 XDG_CONFIG_HOME="$T/xdg"
unset CLAUDE_CODE_SESSION_ID CODEX_THREAD_ID GH_CONFIG_DIR HOME_REPO GIT_DIR GIT_WORK_TREE
git config --global user.name t; git config --global user.email test@users.noreply.github.com; git config --global init.defaultBranch main
WT="$SRC/scripts/worktree"; R="$T/my app"; PASS=0; FAILN=0
eq() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else FAILN=$((FAILN + 1)); echo "FAIL: $1: got '$2', want '$3'"; sed 's/^/    /' "$T/err"; fi; }
add() { "$WT" add "$@" 2>"$T/err"; }
rc() { "$@" >"$T/out" 2>"$T/err"; echo $?; }
save() { git -C "$1" add -A && git -C "$1" commit -qm "$2"; }

git init -q --bare "$T/origin.git"; git clone -q "$T/origin.git" "$R" 2>/dev/null; mkdir -p "$R/web"
printf '*.local.md\n.env*\n.claude/settings.local.json\nbuild/\n' > "$R/.gitignore"; echo 1 > "$R/web/a"
save "$R" one; git -C "$R" push -q origin main; git -C "$R" remote set-head origin main
git clone -q "$T/origin.git" "$T/other"; echo 2 > "$T/other/web/a"; save "$T/other" two; git -C "$T/other" push -q origin main
git -C "$R" checkout -q -b half-done; echo mine > "$R/web/a"   # uncommitted work of someone else
mkdir -p "$R/.claude" "$R/build"; echo l > "$R/CLAUDE.local.md"; echo s > "$R/.claude/settings.local.json"
echo e > "$R/.env"; echo t > "$R/.env.test"; echo b > "$R/build/big"; echo n > "$R/untracked"

W="$R.worktrees/home-7"
eq "add prints the worktree" "$(add "$R" home-7)" "$W"
eq "it starts from the default branch of origin, fetched" "$(cat "$W/web/a") $(git -C "$W" branch --show-current)" "2 home-7"
eq "it pushes nowhere by itself" "$(git -C "$W" rev-parse --abbrev-ref '@{u}' 2>/dev/null)" ""
eq "the checkout is as it was" "$(cat "$R/web/a") $(git -C "$R" branch --show-current)" "mine half-done"
eq "the agents' local files are there" "$(cat "$W/CLAUDE.local.md" "$W/.claude/settings.local.json" | tr '\n' ' ')" "l s "
eq "other ignored files are not" "$(LC_ALL=C ls -A "$W" | tr '\n' ' ')" ".claude .git .gitignore CLAUDE.local.md web "
printf '.env\nbuild/\nuntracked\nweb/a\n' > "$R/.worktreeinclude"; echo own > "$W/CLAUDE.local.md"
eq "add again gives the same one" "$(add "$R" home-7)" "$W"
eq ".worktreeinclude: what it lists, when git ignores it" "$(LC_ALL=C ls -A "$W" | tr '\n' ' ')$(cat "$W/build/big" "$W/web/a" | tr '\n' ' ')" ".claude .env .git .gitignore CLAUDE.local.md build web b 2 "
eq "a file that is there is never written over" "$(cat "$W/CLAUDE.local.md")" own
eq "a folder in the repository" "$(add "$R/web" home-8)" "$R.worktrees/home-8/web"
eq "a folder with nothing git tracks: itself" "$(add "$R/build" x)" "$R/build"
eq "in a worktree: itself" "$(add "$W" home-9)" "$W"

mkdir "$T/plain"; eq "no repository: the folder itself" "$(add "$T/plain" x)" "$T/plain"
git init -q "$T/empty"; eq "no commit: the folder itself" "$(add "$T/empty" x)" "$T/empty"
mkdir "$T/ahome"; git init -q "$T/ahome"; echo repo=a/b > "$T/ahome/home.config"; save "$T/ahome" x
eq "a home: the folder itself" "$(add "$T/ahome" x)" "$T/ahome"
git init -q "$T/alone"; echo 1 > "$T/alone/a"; save "$T/alone" x
eq "no origin: from HEAD" "$(add "$T/alone" x)" "$T/alone.worktrees/x"
mkdir -p "$R.worktrees/taken"; eq "a folder in the way" "$(rc "$WT" add "$R" taken)" 3
eq "a name with a slash" "$(rc "$WT" add "$R" ../x)" 2

echo new > "$W/web/b"; eq "remove: uncommitted work stays" "$(rc "$WT" remove "$W") $(cat "$W/web/b")" "3 new"
save "$W" three; eq "remove" "$(rc "$WT" remove "$W")" 0
eq "remove: the folder is gone, the branch holds the work" "$([ -e "$W" ] || echo gone) $(git -C "$R" show home-7:web/b)" "gone new"
eq "add after remove: the same branch" "$(cat "$(add "$R" home-7)/web/b")" new
git -C "$W" checkout -q --detach; echo x > "$W/web/c"; save "$W" loose; eq "remove: commits on no branch stay" "$(rc "$WT" remove "$W")" 3
eq "remove: never the repository itself" "$(rc "$WT" remove "$R")" 3

# term.sh open
H="$T/home"; mkdir -p "$H/.local"; echo repo=test/home > "$H/home.config"; cp "$SRC/base.manifest" "$H/"
export HOME_ROOT=$H TERM_SH_BACKEND=fake TERM_FAKE_DIR="$T/fake" TERM_SH_POLL=0.01 TERM_SH_OPEN_WAIT=1; mkdir -p "$TERM_FAKE_DIR"
conf() { printf '%s\n' terminal_helpers=on term.max_workers=20 term.min_free_pct=0 term.close_on_read=off "$@" > "$H/.local/config"; }
TS="$SRC/scripts/term/term.sh"
cwd() { local sid; sid=$("$TS" open "$@" 2>"$T/err" | cut -d' ' -f1); jq -r --arg s "$sid" '.[] | select(.session_id == $s) | .cwd' "$H/.local/registry.json"; }
conf
eq "open: a worker gets its worktree" "$(cwd "$R" --issue 12)" "$R.worktrees/home-12"
eq "open: the resume line names it" "$(jq -r '.[-1].resume' "$H/.local/registry.json" | grep -c "my app.worktrees/home-12' && ")" 1
eq "open: an orchestrator does not" "$(cwd "$R" --role orchestrator)" "$R"
eq "open --no-worktree" "$(cwd "$R" --issue 13 --no-worktree)" "$R"
eq "open: a home" "$(cwd "$T/ahome" --issue 14)" "$T/ahome"
eq "open: no worktree, no tab" "$(mkdir -p "$R.worktrees/home-15"; rc "$TS" open "$R" --issue 15) $(jq length "$H/.local/registry.json")" "3 4"
conf worktree.workers=off; eq "open: turned off" "$(cwd "$R" --issue 16)" "$R"

echo "worktree: $PASS passed, $FAILN failed"
[ "$FAILN" = 0 ]
