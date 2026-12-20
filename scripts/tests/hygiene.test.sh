#!/bin/bash
# Tests for .claude/skills/repo-hygiene/scan.sh: each signal fires on a planted line and stays quiet on
# clean English; names come from the environment. Text in another script is written as UTF-8 escapes.
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd -P)
SCAN="$ROOT/.claude/skills/repo-hygiene/scan.sh"
mkdir -p "$ROOT/.local"
T=$(mktemp -d "$ROOT/.local/hygiene-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); echo "FAIL: $*" >&2; }
has() { grep -qF -- "$2" <<<"$1" && ok || bad "$3"; }
hasnt() { grep -qF -- "$2" <<<"$1" && bad "$3" || ok; }

R="$T/repo"; mkdir -p "$R"
git -C "$R" init -q
other=$'\xd0\x9f\xd1\x80\xd0\xb8\xd0\xb2\xd1\x96\xd1\x82'   # a word in Cyrillic letters
{
  printf 'plain english line\n'
  printf '%s\n' "$other"
  printf 'Accents stay: caf\xc3\xa9 \xe2\x80\x94 na\xc3\xafve\n'
  printf 'Quote: \xc2\xabyes\xc2\xbb\n'
  printf 'The owner said so (05.11)\n'
  printf 'see /Us''ers/someone/notes\n'
  printf 'Session 1a2b3c4d resumed\n'
  printf 'Olga said yes\n'
} > "$R/a.md"
git -C "$R" add a.md
git -C "$R" -c user.email=noreply@example.com -c user.name=t commit -qm init

out=$(HYGIENE_NAMES=Olga "$SCAN" "$R" --all)
has "$out" "[non-latin] a.md:2:" "another script is flagged"
hasnt "$out" "a.md:3:" "Latin letters with accents and dashes are not flagged"
hasnt "$out" "a.md:1:" "clean English is not flagged"
has "$out" "[guillemet-quote] a.md:4:" "guillemets are flagged"
has "$out" "[quote-line] a.md:4:" "a Quote: line is flagged"
has "$out" "[attribution] a.md:5:" "generic attribution and dating are flagged"
has "$out" "[private-path] a.md:6:" "a home-folder path is flagged"
has "$out" "[session-ref] a.md:7:" "a session id is flagged"
has "$out" "[attribution] a.md:8:" "a configured name is flagged"
out=$("$SCAN" "$R" --all)
hasnt "$out" "a.md:8:" "no name is flagged without configuration"

printf 'new %s\nclean\n' "$other" > "$R/b.md"
git -C "$R" add b.md
out=$("$SCAN" "$R")
has "$out" "[non-latin] b.md:1:" "staged mode reads added lines"
hasnt "$out" "b.md:2:" "staged mode: clean line"

# An ASCII-only repo: the non-Latin pass finds nothing and the other signals still run.
A="$T/ascii"; mkdir -p "$A"; git -C "$A" init -q
printf 'Quote: yes\nThe owner said yes\nSession 1a2b3c4d resumed\n' > "$A/x.md"
git -C "$A" add x.md; git -C "$A" -c user.email=noreply@example.com -c user.name=t commit -qm init
out=$("$SCAN" "$A" --all); rc=$?
[ "$rc" = 0 ] && ok || bad "ASCII-only repo: exit $rc"
has "$out" "[quote-line] x.md:1:" "ASCII-only repo: quote line still flagged"
has "$out" "[session-ref] x.md:3:" "ASCII-only repo: session id still flagged"
out=$("$SCAN" "$A" x.md); has "$out" "[attribution] x.md:2:" "ASCII-only repo, path mode: attribution flagged"
git -C "$A" add x.md; printf 'clean\n' > "$A/y.md"; git -C "$A" add y.md
"$SCAN" "$A" >/dev/null && ok || bad "staged mode with no hit exits 0"

echo "hygiene: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
