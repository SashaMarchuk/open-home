#!/usr/bin/env bash
# scan.sh <repo> [--all | <path>...]
# Prints lines that may break the repo-hygiene rules. A hit is a signal to judge, not a verdict.
#   no paths : added lines of the staged diff
#   --all    : every tracked file at HEAD
#   <path>.. : those paths at HEAD
# Extra patterns, each a '|'-separated list (environment first, then the home's config when this
# file sits in a home at .claude/skills/repo-hygiene/):
#   HYGIENE_NAMES / hygiene.names                  people whose attribution is flagged ("<name> said")
#   HYGIENE_PRIVATE_PATHS / hygiene.private_paths  path fragments of private material
set -euo pipefail
repo=${1:?usage: scan.sh <repo> [--all | <path>...]}
shift || true

HERE=$(cd "$(dirname "$0")" && pwd -P)
names=${HYGIENE_NAMES:-}
private=${HYGIENE_PRIVATE_PATHS:-}
lib="$HERE/../../../scripts/lib/config"
if [ -f "$lib" ]; then
  HOME_ROOT=$(cd "$HERE/../../.." && pwd -P)
  # shellcheck source=/dev/null
  . "$lib"
  [ -n "$names" ] || names=$(cfg hygiene.names "")
  [ -n "$private" ] || private=$(cfg hygiene.private_paths "")
fi

attribution='[Tt]he owner (said|asked|wants|decided)|[Oo]wner decision [A-Z]?[0-9]|[Oo]wner.s (order|answer)|\(([A-Z][a-z]+ )?[0-9]{2}\.[0-9]{2}(\.[0-9]{2,4})?\)'
[ -z "$names" ] || attribution="$attribution|($names) (said|asked|wants|decided|[0-9]{2}\.[0-9]{2})|($names).s (order|answer|words)"
private_re='/Us''ers/[^/[:space:]]+/|/ho''me/[a-z_][a-z0-9_-]*/|voice-transcript'
[ -z "$private" ] || private_re="$private_re|$private"

# One extended regex per signal; the label is printed before each hit.
signals=(
  'guillemet-quote|«'
  'quote-line|(^|:[0-9]+:)[[:space:]]*(Quote|Gloss):'
  'verbatim|[Vv]erbatim|word for word|[Hh]is words|[Hh]er words|[Oo]wner.s words'
  "attribution|$attribution"
  'session-ref|[Ss]ession `?[0-9a-f]{8}|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
  "private-path|$private_re"
  'transcript-file|transcript\.(json|txt)'
)

# Letters of a script other than Latin (text in another language). Non-ASCII lines are picked
# first in the C locale, then perl keeps those with a non-Latin letter.
non_latin() { # stdin: "path:line:text" lines
  LC_ALL=C grep -a -- $'[\x80-\xff]' | perl -CSD -ne 'print "[non-latin] $_" if /(?=\p{L})\P{Latin}/' || true
}

scan_text() { # stdin: "path:line:text" lines; streamed through a temp file so large repos fit
  local tmp; tmp=$(mktemp)
  cat > "$tmp"
  non_latin < "$tmp"
  for s in "${signals[@]}"; do
    local label=${s%%|*} re=${s#*|}
    grep -E -- "$re" "$tmp" | sed "s/^/[$label] /" || true
  done
  rm -f "$tmp"
}

cd "$repo"
if [ $# -eq 0 ]; then
  git diff --cached -U0 --no-color | awk '
    /^\+\+\+ b\//{f=substr($0,7); next}
    /^@@/{split($3,a,","); n=substr(a[1],2); next}
    /^\+/{print f ":" n ":" substr($0,2); n++}' | scan_text
else
  [ "$1" = "--all" ] && set -- .
  # git grep is fast on large repos: one pass per signal, no copy of the tree.
  # A repo with no non-ASCII line is normal: no match must not stop the other signals.
  { LC_ALL=C git grep -n -I -e $'[\x80-\xff]' HEAD -- "$@" || true; } | sed -e 's/^HEAD://' | non_latin
  for s in "${signals[@]}"; do
    label=${s%%|*} re=${s#*|}
    git grep -n -I -E -e "$re" HEAD -- "$@" | sed -e 's/^HEAD://' -e "s/^/[$label] /" || true
  done
fi
