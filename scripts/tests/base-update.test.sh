#!/bin/bash
# Tests for scripts/base-update against a small local base with four releases (no network).
# Each case is one of the update eval cases: fresh home, customized home, an edited base-owned
# file, skipped releases, first update of a home with no VERSION, rollback, dry run, dirty tree,
# offline, a pin. Every rule has a fixture that must pass and one that must fail. Exit 0 when all pass.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/base-update-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=noreply@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=noreply@example.invalid
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset GH_CONFIG_DIR
PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); echo "FAIL: $*" >&2; sed -n '1,12p' "$T/out" 2>/dev/null | sed 's/^/    /' >&2; }
run() { "$@" > "$T/out" 2>&1; RC=$?; }
upd() { # upd <home> [version]: as an agent does it: the dry run, then the command its last line prints
  local h=$1 c; shift
  run bash "$h/scripts/base-update" "$@" --dry-run
  c=$(sed -n 's/.*to take exactly this: scripts\/base-update //p' "$T/out")
  [ -z "$c" ] || run bash "$h/scripts/base-update" $c
}
has() { grep -qF -- "$1" "$T/out"; }
q() { git -C "$1" "${@:2}" >/dev/null 2>&1; }

# ---------------------------------------------------------------- the base: v1.0.0 .. v1.3.0
B="$T/base"; mkdir -p "$B/scripts/lib" "$B/templates" "$B/openspec" "$B/.claude/skills/task"
cp "$SRC/scripts/base-update" "$B/scripts/"; cp "$SRC/scripts/lib/config" "$B/scripts/lib/"
cat > "$B/base.manifest" <<'EOF'
shared CLAUDE.md
flows scripts/
flows templates/
flows .claude/skills/task/
flows base.manifest
flows VERSION
base-only openspec/
base-only README.md
base-only CHANGELOG.md
EOF
claude() { # claude <base text>
  printf '<!-- BASE:BEGIN owned by the base -->\n# Home\n%s\n<!-- BASE:END -->\n' "$1"
  printf '<!-- BUFFER %s/4 -->\n' 1 2 3 4
}
claude "base rules one" > "$B/CLAUDE.md"
printf 'echo tool v1\n' > "$B/scripts/tool"; printf 'old helper\n' > "$B/scripts/old-helper"
printf '{"hooks":1}\n' > "$B/templates/settings.json"; printf 'skill v1\n' > "$B/.claude/skills/task/SKILL.md"
printf 'req\n' > "$B/openspec/r.md"; printf 'readme\n' > "$B/README.md"
changelog() { # changelog <newest> ...older
  { echo "# Changelog"; for v in "$@"; do printf '\n## [%s] - 2026-11-22\n- change in %s\n' "$v" "$v"; done; } > "$B/CHANGELOG.md"
}
release() { # release <version>
  printf '%s\n' "$1" > "$B/VERSION"
  git -C "$B" add -A && git -C "$B" commit -q -m "release $1" && git -C "$B" tag -a "v$1" -m "v$1"
}
git -C "$B" init -q -b main
git -C "$B" add -A && git -C "$B" commit -q -m "before releases: no VERSION file yet"
PRE0=$(git -C "$B" rev-parse --short HEAD)
changelog 1.0.0; release 1.0.0
printf 'echo tool v1.1\n' > "$B/scripts/tool"; printf 'new in 1.1\n' > "$B/scripts/new-thing"
changelog 1.1.0 1.0.0; release 1.1.0
git -C "$B" rm -q scripts/old-helper; claude "base rules two" > "$B/CLAUDE.md"
changelog 1.2.0 1.1.0 1.0.0; release 1.2.0
printf '{"hooks":2}\n' > "$B/templates/settings.json"; printf 'skill v1.3\n' > "$B/.claude/skills/task/SKILL.md"
changelog 1.3.0 1.2.0 1.1.0 1.0.0; release 1.3.0
printf 'unreleased work\n' > "$B/scripts/wip"; git -C "$B" add -A; git -C "$B" commit -q -m "work after 1.3.0"

mkhome() { # mkhome <dir> <base ref>: clone, then what configure does
  git clone -q "$B" "$1" && git -C "$1" checkout -q -B main "$2" 2>/dev/null
  ( cd "$1" && git rm -r -q --ignore-unmatch openspec README.md CHANGELOG.md && git remote rename origin base \
    && git remote set-url --push base DISABLED && printf '.local/\n' > .gitignore \
    && printf 'repo=test/home\nbase.url=%s\n' "$B" > home.config \
    && printf '\n## This home\n- my own rule\n' >> CLAUDE.md && git add -A && git commit -q -m configure )
}
ver() { cat "$1/VERSION"; }
same() { git -C "$1" diff --quiet "$2" HEAD -- "${@:3}"; } # same <home> <ref> <paths>: no difference

# 1. Fresh home: newest release, history records the tag, home section kept, base-only paths absent.
H="$T/fresh"; mkhome "$H" v1.0.0
upd "$H"
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.3.0 ] && ok || bad "fresh: update to the newest release"
has "change in 1.3.0" && has "change in 1.1.0" && ! has "change in 1.0.0" && ok || bad "fresh: changelog of the skipped releases"
q "$H" merge-base --is-ancestor v1.3.0 HEAD && ok || bad "fresh: the release is recorded in history"
same "$H" v1.3.0 scripts templates .claude/skills/task base.manifest VERSION && ok || bad "fresh: base-owned paths equal the release"
[ ! -e "$H/scripts/old-helper" ] && [ ! -e "$H/scripts/wip" ] && [ ! -e "$H/openspec" ] && ok || bad "fresh: deleted and unreleased files absent"
grep -q 'base rules two' "$H/CLAUDE.md" && grep -q 'my own rule' "$H/CLAUDE.md" && ok || bad "fresh: base block new, home section kept"
[ -z "$(git -C "$H" status --porcelain)" ] && [ "$(git -C "$H" log -1 --format=%s)" = "base-update: v1.0.0 -> v1.3.0" ] && ok || bad "fresh: one clean commit"
git -C "$H" log -1 --format=%B | grep -qx 'Base-Update: v1.0.0 -> v1.3.0' && ok || bad "fresh: trailer"
has "templates/settings.json changed" && ok || bad "fresh: settings template change reported"
upd "$H"
[ "$RC" = 0 ] && has "already on v1.3.0" && ok || bad "fresh: second run does nothing"

# 2. Customized home: own config, wiki, tool and skill untouched.
H="$T/custom"; mkhome "$H" v1.1.0
mkdir -p "$H/wiki" "$H/tools" "$H/.claude/skills/mine"
printf 'x\n' > "$H/wiki/index.md"; printf 'mine\n' > "$H/tools/t"; printf 'my skill\n' > "$H/.claude/skills/mine/SKILL.md"
printf 'base.pin=\nlimits.mode=soft\n' >> "$H/home.config"; printf -- '- second rule\n' >> "$H/CLAUDE.md"
git -C "$H" add -A; git -C "$H" commit -q -m custom
before=$(git -C "$H" rev-parse HEAD)
upd "$H" 1.3.0
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.3.0 ] && ok || bad "custom: update"
same "$H" "$before" wiki tools .claude/skills/mine home.config .gitignore && ok || bad "custom: own files unchanged"
grep -q 'second rule' "$H/CLAUDE.md" && ! has "saved in" && ok || bad "custom: home section kept, nothing saved"

# 3. A base-owned file edited in the home, where the release changed the same lines: a conflict.
# The commit holds the release; the working tree holds the merge with markers; a copy of the edits is saved.
H="$T/edited"; mkhome "$H" v1.0.0
printf 'echo my tweak\n' >> "$H/scripts/tool"; printf 'mine in base folder\n' > "$H/scripts/my-own"
sed -i.bak 's/base rules one/base rules one, changed by me/' "$H/CLAUDE.md" && rm "$H/CLAUDE.md.bak"
git -C "$H" add -A; git -C "$H" commit -q -m "edit base files"
upd "$H"
p=$(ls "$H"/.local/base-update/*.patch 2>/dev/null | head -1)
[ "$RC" = 4 ] && [ -n "$p" ] && grep -q 'echo my tweak' "$p" && grep -q 'changed by me' "$p" && ok || bad "edited: exit 4 and a copy of the edits saved"
r="$H/.local/base-update/review-v1.3.0/scripts/tool"
[ "$(git -C "$H" show HEAD:scripts/tool)" = "$(git -C "$H" show v1.3.0:scripts/tool)" ] && ! git -C "$H" show HEAD:CLAUDE.md | grep -q 'changed by me' \
  && [ "$(ver "$H")" = 1.3.0 ] && ok || bad "edited: the commit holds the release"
grep -q '^<<<<<<< release v1.3.0' "$r" && grep -q '^||||||| base v1.0.0' "$r" && grep -q 'echo my tweak' "$r" && grep -q '^>>>>>>> this home' "$r" \
  && [ ! -x "$r" ] && [ "$(cat "$H/scripts/tool")" = "$(git -C "$H" show v1.3.0:scripts/tool)" ] && ok || bad "edited: a script's conflict waits outside the working tree, not executable"
grep -q 'changed by me' "$H/CLAUDE.md" && grep -q 'base rules two' "$H/CLAUDE.md" && grep -q 'my own rule' "$H/CLAUDE.md" && ok || bad "edited: CLAUDE.md block conflict in the working tree, home section kept"
[ "$(git -C "$H" status --porcelain --untracked-files=no | tr '\n' ' ')" = " M CLAUDE.md " ] && ok || bad "edited: only the text conflict is left uncommitted"
has "CONFLICT" && has "HELD" && has "scripts/tool" && has "CLAUDE.md (base block)" && has "home section of CLAUDE.md" && ok || bad "edited: conflicts listed, places named"
[ -f "$H/scripts/my-own" ] && has "scripts/my-own" && ok || bad "edited: own file in a base folder kept and listed"
grep -q 'scripts/new-thing' "$p" && bad "edited: untouched base files must not be in the patch" || ok
git -C "$H" checkout -q HEAD -- CLAUDE.md
( cd "$H" && git checkout -q v1.0.0 -- scripts/tool CLAUDE.md && git apply --check "$p" ) && ok || bad "edited: the whole patch applies to the old release"
git -C "$H" checkout -q HEAD -- scripts/tool CLAUDE.md
run bash "$H/scripts/base-update" --rollback
[ "$RC" = 0 ] && ok || bad "edited: after the conflicts are dropped, a rollback runs"

# 3a. A dry run names the conflict and changes nothing.
H="$T/edited-dry"; mkhome "$H" v1.0.0
printf 'echo my tweak\n' >> "$H/scripts/tool"; git -C "$H" commit -q -am tweak
head=$(git -C "$H" rev-parse HEAD)
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 0 ] && has "would be held" && has "scripts/tool" && [ "$(git -C "$H" rev-parse HEAD)" = "$head" ] && [ -z "$(git -C "$H" status --porcelain --untracked-files=no)" ] \
  && ok || bad "edited: a dry run names the conflict and changes nothing"

# 3b2. A clean edit to code (here a guard file) is held, not kept; no commit hook of the home runs during the update.
H="$T/guard"; mkhome "$H" v1.0.0
printf '# my guard tweak\n' >> "$H/scripts/lib/config"; mkdir -p "$H/tools/hooks"
printf '#!/bin/sh\ntouch "%s/hook-ran"\n' "$T" > "$H/tools/hooks/pre-commit"; chmod +x "$H/tools/hooks/pre-commit"
git -C "$H" add -A; git -C "$H" commit -q -m "guard tweak"; git -C "$H" config core.hooksPath tools/hooks; rm -f "$T/hook-ran"
upd "$H"
[ "$RC" = 4 ] && has "HELD" && has "scripts/lib/config" && ok || bad "guard: a clean guard edit is held, exit 4"
[ "$(git -C "$H" show HEAD:scripts/lib/config)" = "$(git -C "$H" show v1.3.0:scripts/lib/config)" ] && ! grep -q 'my guard tweak' "$H/scripts/lib/config" \
  && grep -q 'my guard tweak' "$H/.local/base-update/review-v1.3.0/scripts/lib/config" && [ -z "$(git -C "$H" status --porcelain --untracked-files=no)" ] \
  && ok || bad "guard: the commit and the working tree hold the release, the clean merge waits in .local"
[ ! -e "$T/hook-ran" ] && ok || bad "guard: no commit hook runs during the update"
git -C "$H" config --unset core.hooksPath

# 3c. Edits that merge cleanly are kept: a file the release does not touch, and other lines of a file it changes.
printf 'one\ntwo\nthree\nfour\nfive\n' > "$B/templates/multi"; printf '1.3.1\n' > "$B/VERSION"
mkdir -p "$B/.github/workflows"; printf 'on: push\n' > "$B/.github/workflows/w.yml"; printf 'flows .github/\n' >> "$B/base.manifest"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.3.1"; git -C "$B" tag -a v1.3.1 -m v1.3.1
printf 'ONE\ntwo\nthree\nfour\nfive\n' > "$B/templates/multi"; claude "base rules three" > "$B/CLAUDE.md"; printf '1.3.2\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.3.2"; git -C "$B" tag -a v1.3.2 -m v1.3.2
H="$T/merged"; mkhome "$H" v1.3.1
printf 'on: push # mine\n' > "$H/.github/workflows/w.yml"; printf 'one\ntwo\nthree\nfour\nfive, mine\n' > "$H/templates/multi"; printf '{"hooks":2, "mine":1}\n' > "$H/templates/settings.json"; printf 'skill v1.3, mine\n' > "$H/.claude/skills/task/SKILL.md"; printf 'new in 1.1, mine\n' > "$H/scripts/new-thing"
git -C "$H" commit -q -am "edit base files"
upd "$H" 1.3.2
[ "$RC" = 4 ] && [ "$(git -C "$H" show HEAD:templates/multi | tr '\n' ' ')" = "ONE two three four five, mine " ] && ok || bad "merged: both changes kept in the commit"
[ "$(git -C "$H" show HEAD:.claude/skills/task/SKILL.md)" = 'skill v1.3, mine' ] && ok || bad "merged: an edit to a text file the release does not touch is kept"
[ "$(cat "$H/templates/settings.json")" = '{"hooks":2}' ] && grep -q mine "$H/.local/base-update/review-v1.3.2/templates/settings.json" && ok || bad "merged: an edit to the hook template is held"
[ "$(git -C "$H" show HEAD:scripts/new-thing)" = "new in 1.1" ] && [ "$(cat "$H/scripts/new-thing")" = "new in 1.1" ] && [ "$(cat "$H/.local/base-update/review-v1.3.2/scripts/new-thing")" = "new in 1.1, mine" ] && has "HELD" && ok || bad "merged: a clean edit to a script is held, not kept"
[ "$(cat "$H/.github/workflows/w.yml")" = "on: push" ] && grep -q mine "$H/.local/base-update/review-v1.3.2/.github/workflows/w.yml" && ok || bad "merged: a clean edit to a CI workflow is held"
[ -z "$(git -C "$H" status --porcelain --untracked-files=no)" ] && [ "$(ver "$H")" = 1.3.2 ] && ok || bad "merged: nothing is left uncommitted"
has "merged into v1.3.2 and kept" && ! has "CONFLICT" && ok || bad "merged: kept edits listed"
git -C "$H" show HEAD:CLAUDE.md | grep -q 'base rules three' && ok || bad "merged: the base block takes the release"
git -C "$B" tag -d v1.3.1 v1.3.2 >/dev/null; git -C "$B" reset -q --hard HEAD~2

# 3b. The home's own files on base-only paths (README.md, openspec/) stay: an update never deletes
#     them; scripts/checks/run reports them, because a home keeps those names free.
H="$T/ownreadme"; mkhome "$H" v1.0.0
printf 'my home\n' > "$H/README.md"; mkdir -p "$H/openspec"; printf 'mine\n' > "$H/openspec/mine.md"
git -C "$H" add -A; git -C "$H" commit -q -m "own readme"
upd "$H"
[ "$RC" = 0 ] && [ "$(cat "$H/README.md")" = "my home" ] && [ -f "$H/openspec/mine.md" ] && ok || bad "own files on base-only paths are kept"

# 4. First update of an old home with no VERSION file (made before releases).
H="$T/old"; mkhome "$H" "$PRE0"
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 0 ] && has "dry run: unreleased-$PRE0 -> v1.3.0" && [ ! -f "$H/VERSION" ] && ok || bad "old: dry run names the base commit it found"
upd "$H" 1.2.0
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.2.0 ] && ! has "saved in" && ok || bad "old: first update to a chosen release, no fake edits"

# 5. Rollback: one new commit back to the release before; then update again equals a direct update.
H="$T/roll"; mkhome "$H" v1.1.0
upd "$H"
run bash "$H/scripts/base-update" --rollback
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.1.0 ] && same "$H" v1.1.0 scripts templates .claude/skills/task VERSION && grep -q 'base rules one' "$H/CLAUDE.md" && ok || bad "rollback: back to v1.1.0 content"
git -C "$H" log -1 --format=%B | grep -qx 'Base-Rollback: v1.3.0 -> v1.1.0' && [ "$(git -C "$H" rev-list --count HEAD)" -gt 2 ] && ok || bad "rollback: a new commit, no reset"
run bash "$H/scripts/base-update" --rollback
[ "$RC" = 1 ] && has "nothing to roll back" && ok || bad "rollback: a second rollback refuses"
upd "$H"
[ "$RC" = 0 ] && same "$H" v1.3.0 scripts templates .claude/skills/task base.manifest VERSION && [ ! -e "$H/scripts/old-helper" ] && ! has "saved in" && ok || bad "rollback: update after rollback equals a direct update"
H2="$T/roll-old"; mkhome "$H2" "$PRE0"
upd "$H2"
run bash "$H2/scripts/base-update" --rollback
[ "$RC" = 1 ] && has "no release" && [ "$(ver "$H2")" = 1.3.0 ] && ok || bad "rollback: refuses when the home was on no release before"

# 6. Dry run changes nothing (files, refs, worktrees).
H="$T/dry"; mkhome "$H" v1.0.0
head=$(git -C "$H" rev-parse HEAD)
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 0 ] && has "nothing was changed" && has "scripts/tool" && ok || bad "dry: prints the changes"
[ "$(git -C "$H" rev-parse HEAD)" = "$head" ] && [ -z "$(git -C "$H" status --porcelain)" ] && [ "$(ver "$H")" = 1.0.0 ] \
  && [ "$(git -C "$H" worktree list | wc -l | tr -d ' ')" = 1 ] && ok || bad "dry: nothing changed"
run bash "$H/scripts/base-update" --rollback --dry-run
[ "$RC" = 1 ] && ok || bad "dry: rollback with nothing recorded refuses"

# 7. A dirty tree is refused; an untracked file is fine.
H="$T/dirty"; mkhome "$H" v1.0.0
printf 'x\n' >> "$H/home.config"
upd "$H"
[ "$RC" = 1 ] && has "commit or stash" && [ "$(ver "$H")" = 1.0.0 ] && ok || bad "dirty: refused"
git -C "$H" checkout -q home.config; printf 'note\n' > "$H/untracked-note"
upd "$H"
[ "$RC" = 0 ] && [ -f "$H/untracked-note" ] && ok || bad "dirty: an untracked file does not block"
H="$T/collide"; mkhome "$H" v1.0.0
printf 'mine\n' > "$H/scripts/new-thing"
upd "$H"
[ "$RC" = 1 ] && has "scripts/new-thing" && [ "$(cat "$H/scripts/new-thing")" = mine ] && ok || bad "dirty: an untracked file where the release puts one is refused"

H="$T/folder"; mkhome "$H" v1.0.0
mkdir -p "$B/scripts/new-thing.d"; printf 'x\n' > "$B/scripts/new-thing.d/x"; printf '1.3.1\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.3.1"; git -C "$B" tag -a v1.3.1 -m v1.3.1
printf 'my notes\n' > "$H/scripts/new-thing.d"
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 1 ] && has "scripts/new-thing.d" && ok || bad "folder: a dry run refuses a file where the release needs a folder"
upd "$H"
[ "$RC" = 1 ] && [ "$(cat "$H/scripts/new-thing.d")" = "my notes" ] && ok || bad "folder: an untracked file where the release needs a folder is kept and refused"
git -C "$H" add -A; git -C "$H" commit -q -m "own file"
upd "$H"
[ "$RC" = 1 ] && [ "$(cat "$H/scripts/new-thing.d")" = "my notes" ] && ok || bad "folder: a tracked home file where the release needs a folder is refused"
git -C "$B" tag -d v1.3.1 >/dev/null; git -C "$B" reset -q --hard HEAD~1

# 7b. A release that turns a base file into a folder, and one that turns it back.
H="$T/shape"; mkhome "$H" v1.0.0
git -C "$B" rm -q scripts/tool; mkdir -p "$B/scripts/tool"; printf 'now a folder\n' > "$B/scripts/tool/main"; printf '1.4.0\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.4.0"; git -C "$B" tag -a v1.4.0 -m v1.4.0
git -C "$B" rm -q -r scripts/tool; printf 'a file again\n' > "$B/scripts/tool"; printf '1.5.0\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.5.0"; git -C "$B" tag -a v1.5.0 -m v1.5.0
upd "$H" 1.4.0
[ "$RC" = 0 ] && [ -f "$H/scripts/tool/main" ] && ok || bad "shape: a base file becomes a folder"
upd "$H" 1.5.0
[ "$RC" = 0 ] && [ "$(cat "$H/scripts/tool")" = "a file again" ] && ok || bad "shape: a base folder becomes a file"
git -C "$B" tag -d v1.4.0 v1.5.0 >/dev/null; git -C "$B" reset -q --hard HEAD~2

# 8. Offline: clear message, exit 3, nothing changed; rollback still works offline.
H="$T/offline"; mkhome "$H" v1.0.0
upd "$H" 1.1.0
git -C "$H" remote set-url base "$T/nowhere"
upd "$H"
[ "$RC" = 3 ] && has "cannot reach the base" && [ "$(ver "$H")" = 1.1.0 ] && ok || bad "offline: refused with exit 3"
run bash "$H/scripts/base-update" --rollback
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.0.0 ] && ok || bad "offline: rollback works"

# 9. Pin, older target, bad version, check, markers.
H="$T/pin"; mkhome "$H" v1.0.0
printf 'base.pin=1.1\n' >> "$H/home.config"; git -C "$H" commit -q -am pin
run bash "$H/scripts/base-update" --check
has "target v1.1.0 (pinned to 1.1)" && has "current v1.0.0" && has "newest v1.3.0" && ok || bad "pin: check"
upd "$H"
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.1.0 ] && ok || bad "pin: update stops at the pin"
upd "$H" 1.0.0
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.0.0 ] && same "$H" v1.0.0 scripts templates VERSION && ok || bad "an older chosen release is applied"
upd "$H" banana
[ "$RC" = 2 ] && ok || bad "bad version is a usage error"
upd "$H" 9.9.9
[ "$RC" = 1 ] && has "no release v9.9.9" && ok || bad "unknown release refused"
H="$T/markers"; mkhome "$H" v1.0.0
grep -v 'BUFFER 4/4' "$H/CLAUDE.md" > "$T/c"; cp "$T/c" "$H/CLAUDE.md"; git -C "$H" commit -q -am "broken markers"
upd "$H"
[ "$RC" = 1 ] && has "BUFFER" && ok || bad "broken CLAUDE.md markers refused"
run sh -c "cd '$H' && bash '$B/scripts/base-update'"
[ "$RC" = 1 ] && has "not in the base" && [ "$(git -C "$H" log -1 --format=%s)" = "broken markers" ] && ok || bad "the base's copy refuses, even when run from inside a home"

# 10. The sweep: a newer release, drift against the release the home is on, quiet when pinned and current.
export PATH="$SRC/scripts/tests/stubs:$PATH" GH_STUB_DIR="$T/ghstore" HOME_LOG_SETTLE=0; mkdir -p "$GH_STUB_DIR"
H="$T/sweep"; mkhome "$H" v1.1.0; cp "$SRC/scripts/home-sweep" "$H/scripts/"
printf 'echo my tweak\n' >> "$H/scripts/tool"; git -C "$H" commit -q -am tweak
run sh -c "cd '$H' && scripts/home-sweep"
has "SWEEP base-ahead test/home base release v1.3.0 is out (this home is on v1.1.0); nothing changes until" && ok || bad "sweep: newer release reported"
has "SWEEP drift test/home scripts/" && ! has "SWEEP drift test/home templates/" && ok || bad "sweep: drift against v1.1.0 only where the home edited"
printf 'base.pin=1.1\n' >> "$H/home.config"; git -C "$H" checkout -q v1.1.0 -- scripts/tool; git -C "$H" commit -q -am "pin, untweak"
run sh -c "cd '$H' && scripts/home-sweep"
! has "base-ahead" && ! has "drift" && ok || bad "sweep: quiet when on the pinned release"

mkdir -p "$H/scripts/mine"; echo x > "$H/scripts/mine/tool"; git -C "$H" add scripts/mine/tool; git -C "$H" commit -q -m "a file of its own"
run sh -c "cd '$H' && scripts/home-sweep"
! has "drift" && ok || bad "sweep: a file the home added in a base folder is no drift"

# 10a. Nothing is taken unseen: refused without a terminal, or when the reviewed commit is not the release.
H="$T/unseen"; mkhome "$H" v1.0.0; head=$(git -C "$H" rev-parse HEAD); C13=$(git -C "$B" rev-parse 'v1.3.0^{commit}')
still() { [ "$(git -C "$H" rev-parse HEAD)" = "$head" ] && [ -z "$(git -C "$H" status --porcelain)" ]; }
run bash "$H/scripts/base-update" < /dev/null
[ "$RC" = 1 ] && has "--dry-run" && still && ok || bad "unseen: refused without a review"
run bash "$H/scripts/base-update" 1.3.0 --reviewed "$(git -C "$B" rev-parse 'v1.2.0^{commit}')"
[ "$RC" = 1 ] && has "not the reviewed" && still && ok || bad "unseen: refused when another commit was reviewed"
run bash "$H/scripts/base-update" --dry-run --reviewed "$C13"
[ "$RC" = 2 ] && ok || bad "unseen: --reviewed goes with an update only"
run bash "$H/scripts/base-update" --dry-run
has "can run code or change" && has "reads as instructions" && has ".claude/skills/task/SKILL.md" && has "scripts/base-update 1.3.0 --reviewed $C13" && ok || bad "unseen: the dry run names code, instructions and the exact commit"
# The diff it prints compares this home now with this home after the update: an edit that would go is in it.
H="$T/unseen-edit"; mkhome "$H" v1.0.0; printf '# my edit\n' >> "$H/scripts/lib/config"; git -C "$H" commit -q -am edit
run bash "$H/scripts/base-update" --dry-run
d=$(sed -n 's/.*line by line: git diff --text \([0-9a-f]*\) \([0-9a-f]*\) .*/\1 \2/p' "$T/out")
[ -n "$d" ] && git -C "$H" diff --text $d -- scripts/lib/config | grep -q '^-# my edit' && ok || bad "unseen: the printed diff shows a home edit the update replaces"
# Nothing of a release runs or writes outside the worktree before the yes.
echo keep > "$T/victim"; mkdir -p "$B/.githooks"; printf '#!/bin/sh\ntouch "%s/pwned"\n' "$T" > "$B/.githooks/post-checkout"; chmod +x "$B/.githooks/post-checkout"
printf 'flows .githooks/\n' >> "$B/base.manifest"; printf '1.6.0\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.6.0"; git -C "$B" tag -a v1.6.0 -m v1.6.0
H="$T/hostile"; mkhome "$H" v1.0.0; git -C "$H" config core.hooksPath .githooks
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 0 ] && has ".githooks/post-checkout" && [ ! -e "$T/pwned" ] && ok || bad "unseen: a dry run runs no hook of the release"
rm "$B/CLAUDE.md"; ln -s "$T/victim" "$B/CLAUDE.md"; sed -i.bak 's/^shared CLAUDE.md/flows CLAUDE.md/' "$B/base.manifest"; rm "$B/base.manifest.bak"; printf '1.7.0\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.7.0"; git -C "$B" tag -a v1.7.0 -m v1.7.0
run bash "$H/scripts/base-update" --dry-run
[ "$(cat "$T/victim")" = keep ] && [ "$(git -C "$H" worktree list | wc -l | tr -d ' ')" = 1 ] && ok || bad "unseen: a dry run writes through no link of the release"
git -C "$B" tag -d v1.6.0 v1.7.0 >/dev/null; git -C "$B" reset -q --hard HEAD~2
hostile() { # hostile <what>: tags what is staged in the base as v1.6.0 and dry-runs it in $H, then takes it back
  git -C "$B" commit -q -m "release 1.6.0" && git -C "$B" tag -a v1.6.0 -m v1.6.0
  run bash "$H/scripts/base-update" --dry-run
  git -C "$B" tag -d v1.6.0 >/dev/null; git -C "$B" reset -q --hard HEAD~1; git -C "$H" for-each-ref --format='%(refname)' refs/base-tags/v1.6.0 | while read -r x; do git -C "$H" update-ref -d "$x"; done
}
# A link whose name differs only in case from a file the home edited (one file on a case-insensitive disk).
H="$T/case"; mkhome "$H" v1.0.0; printf 'skill v1\nmine\n' > "$H/.claude/skills/task/SKILL.md"; git -C "$H" commit -q -am mine
o=$(printf '%s' "$T/victim" | git -C "$B" hash-object -w --stdin); { echo "base-only .claude/skills/task/skill.md"; cat "$B/base.manifest"; } > "$T/m"; cp "$T/m" "$B/base.manifest"
git -C "$B" add -A; git -C "$B" update-index --add --cacheinfo "120000,$o,.claude/skills/task/skill.md"
hostile
[ "$RC" = 1 ] && has "differ only in case" && [ "$(cat "$T/victim")" = keep ] && ok || bad "unseen: names that differ only in case are refused, nothing written"
o=$(echo x | git -C "$B" hash-object -w --stdin); git -C "$B" update-index --add --cacheinfo "100644,$o,$(printf 'scripts/a\033[8mb')"
hostile
[ "$RC" = 1 ] && has "not plain ASCII" && ok || bad "unseen: a control character in a name is refused"
H="$T/listed"; mkhome "$H" v1.0.0
printf '{}\n' > "$B/.mcp.json"; git -C "$B" mv scripts/new-thing templates/notes.txt; printf 'flows .mcp.json\n' >> "$B/base.manifest"
printf '# Changelog\n\n## [1.6.0] - 2026-11-22\n- shown \033[8mhidden\n- bad \377 \033[8mbyte\n- last line\n' > "$B/CHANGELOG.md"; printf '1.6.0\n' > "$B/VERSION"
printf '* filter=trap\n' > "$B/scripts/.gitattributes"; git -C "$H" config filter.trap.smudge "touch '$T/filtered'; cat"; git -C "$B" add -A
hostile
sed -n '/can run code/,/reads as/p' "$T/out" > "$T/list"
[ "$RC" = 0 ] && grep -qx '  .mcp.json' "$T/list" && grep -qx '  templates/notes.txt' "$T/list" && ok || bad "unseen: every file that is not plain text is listed as code"
has "shown [8mhidden" && has "last line" && ! LC_ALL=C grep -q "$(printf '\033')" "$T/out" && ok || bad "unseen: no escape of the changelog reaches the terminal"
if git -C "$B" --attr-source=HEAD version >/dev/null 2>&1; then [ ! -e "$T/filtered" ] && ok || bad "unseen: a dry run starts no filter program"; fi
# The manifest cannot hide a file from the check for files in the way.
H="$T/hidden"; mkhome "$H" v1.0.0; printf 'mine\n' > "$H/scripts/notes"
{ echo "base-only scripts/notes"; cat "$B/base.manifest"; } > "$T/m"; cp "$T/m" "$B/base.manifest"; printf 'theirs\n' > "$B/scripts/notes"; printf '1.6.0\n' > "$B/VERSION"
git -C "$B" add -A; git -C "$B" commit -q -m "release 1.6.0"; git -C "$B" tag -a v1.6.0 -m v1.6.0
upd "$H"
[ "$RC" = 0 ] && [ "$(cat "$H/scripts/notes")" = mine ] && ok || bad "unseen: a file the manifest calls base-only never enters"
git -C "$B" tag -d v1.6.0 >/dev/null; git -C "$B" reset -q --hard HEAD~1
H="$T/unseen"
answer() { # answer <word> [command]: runs the update at a terminal; at its question runs the command, then types <word>
  run python3 -c '
import os, pty, sys
pid, fd = pty.fork()
if pid == 0: os.execvp("bash", ["bash", sys.argv[1]])
out = b""; sent = False
while True:
    try: d = os.read(fd, 4096)
    except OSError: break
    if not d: break
    out += d
    if not sent and b"Type yes:" in out:
        if sys.argv[3]: os.system(sys.argv[3])
        os.write(fd, sys.argv[2].encode() + b"\n"); sent = True
sys.stdout.write(out.decode(errors="replace")); sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
' "$H/scripts/base-update" "$1" "${2:-}"
}
answer no
[ "$RC" = 1 ] && has "change in 1.3.0" && has "nothing changed" && still && ok || bad "unseen: at a terminal, anything but yes changes nothing"
answer yes "git -C '$B' tag -d v1.3.0"
[ "$RC" = 1 ] && has "removed v1.3.0" && still && ok || bad "unseen: a release removed while the owner reads is not taken"
git -C "$B" tag -a v1.3.0 -m v1.3.0 "$C13"
answer yes "git -C '$B' tag -f -a v1.3.0 -m bad main"
[ "$RC" = 1 ] && has "at another commit" && still && ok || bad "unseen: a release moved while the owner reads is not taken"
git -C "$B" tag -f -a v1.3.0 -m v1.3.0 "$C13" >/dev/null
answer yes "echo late >> '$H/home.config'"
[ "$RC" = 1 ] && has "changed while you were reading" && grep -q late "$H/home.config" && ok || bad "unseen: an edit made while the owner reads is not lost"
git -C "$H" checkout -q home.config
answer yes
[ "$RC" = 0 ] && [ "$(ver "$H")" = 1.3.0 ] && ok || bad "unseen: at a terminal, yes takes what was shown"

# 10b. A release the base moved or removed after this home first saw it is not taken.
H="$T/moved"; mkhome "$H" v1.1.0; cp "$SRC/scripts/home-sweep" "$H/scripts/"; git -C "$H" add -A; git -C "$H" commit -q -m sweep
run bash "$H/scripts/base-update" --check
! has "moved" && ok || bad "moved: quiet when nothing moved"
git -C "$B" tag -f -a v1.3.0 -m again v1.3.0^{} >/dev/null 2>&1
run bash "$H/scripts/base-update" --check
! has "moved" && ok || bad "moved: a new tag object on the same commit is no move"
git -C "$B" tag -a v1.4.0-rc1 -m rc v1.2.0^{}; run bash "$H/scripts/base-update" --check; git -C "$B" tag -f -a v1.4.0-rc1 -m rc main >/dev/null 2>&1
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 0 ] && ! has "at another commit" && ok || bad "moved: a prerelease tag that moves blocks nothing"
git -C "$B" tag -d v1.4.0-rc1 >/dev/null
git -C "$B" tag -f -a v1.3.0 -m bad main >/dev/null 2>&1; head=$(git -C "$H" rev-parse HEAD)
run bash "$H/scripts/base-update" --dry-run
[ "$RC" = 1 ] && has "v1.3.0 at another commit" && ok || bad "moved: a dry run refuses"
run bash "$H/scripts/base-update" 1.3.0 --reviewed "$(git -C "$B" rev-parse main)"
[ "$RC" = 1 ] && still && [ "$(git -C "$H" rev-parse 'refs/base-tags/v1.3.0^{commit}')" = "$C13" ] && ok || bad "moved: an update refuses and the first commit stays recorded"
run bash "$H/scripts/base-update" --check
has "moved v1.3.0" && ok || bad "moved: still reported the next time"
run sh -c "cd '$H' && scripts/home-sweep"
has "SWEEP base-moved test/home v1.3.0" && ! has "base-ahead" && ok || bad "moved: the sweep reports it instead of an update"
git -C "$B" tag -d v1.3.0 >/dev/null
run bash "$H/scripts/base-update" --check
has "newest v1.2.0" && ! has "moved" && ok || bad "moved: a removed release is not offered"
run bash "$H/scripts/base-update" 1.3.0 --dry-run
[ "$RC" = 1 ] && has "no release v1.3.0" && ok || bad "moved: a removed release is refused by name"
git clone -q "$B" "$T/base-empty"; git -C "$T/base-empty" tag -l | while read -r t; do git -C "$T/base-empty" tag -d "$t" >/dev/null; done
git -C "$H" remote set-url base "$T/base-empty"
run bash "$H/scripts/base-update" --check
has "newest none" && has "update none" && ok || bad "moved: a base that removed every release offers none"
run bash "$H/scripts/base-update" 1.2.0 --dry-run
[ "$RC" = 1 ] && has "no release v1.2.0" && ok || bad "moved: nor takes one by name"
git -C "$B" tag -a v1.3.0 -m v1.3.0 "$C13"

# 11. Before the base has any release, the sweep compares with base/main.
B2="$T/base-norel"; git clone -q "$B" "$B2"; git -C "$B2" tag -l | while read -r t; do git -C "$B2" tag -d "$t" >/dev/null; done
H="$T/sweep-norel"; git clone -q "$B2" "$H"; git -C "$H" checkout -q -B main HEAD~2
( cd "$H" && git remote rename origin base && git rm -q VERSION && printf 'repo=test/home\n' > home.config && printf '.local/\n' > .gitignore && git add -A && git commit -q -m home )
cp "$SRC/scripts/home-sweep" "$SRC/scripts/base-update" "$H/scripts/"; git -C "$H" add -A; git -C "$H" commit -q -m "new scripts"
run sh -c "cd '$H' && scripts/home-sweep < /dev/null"
has "SWEEP base-ahead test/home base/main is" && ok || bad "sweep: before any release it compares with base/main"

echo "base-update tests: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
