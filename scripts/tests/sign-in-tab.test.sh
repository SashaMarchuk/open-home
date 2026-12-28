#!/usr/bin/env bash
# Tests of scripts/sign-in-tab. The JavaScript runs in node against a stand-in page.
set -u
SRC=$(cd "$(dirname "$0")/../.." && pwd -P)
T=$(mktemp -d "${TMPDIR:-/tmp}/sign-in-tab-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
unset HOME_ROOT GH_CONFIG_DIR
mkdir -p "$T/.local" "$T/scripts/lib"; cp "$SRC/scripts/sign-in-tab" "$T/scripts/"; cp "$SRC/scripts/lib/config" "$T/scripts/lib/"
TAB="$T/scripts/sign-in-tab"; PASS=0; FAILN=0
eq() { if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else FAILN=$((FAILN + 1)); echo "FAIL: $1: got '$2', want '$3'"; fi; }
conf() { printf '%s\n' "$@" > "$T/home.config"; }
out() { "$TAB" "$@" 2>/dev/null; echo "rc $?"; }

conf repo=test/home
eq "unset: on, the account alone" "$(out person.one)" "person.one
rc 0"
eq "a phone number, spaces made single" "$(out ' +00  000 ')" "+00 000
rc 0"
conf 'sign_in_tab.title=Sign in: {account} ({account})'
eq "the owner's own text" "$(out 'a&b\1')" 'Sign in: a&b\1 (a&b\1)
rc 0'
conf 'sign_in_tab.title=Waiting for you'
eq "a text without the account" "$(out x)" "Waiting for you
rc 0"
conf sign_in_tab.title=
eq "an empty text is the default" "$(out x)" "x
rc 0"
conf sign_in_tab=off
eq "off: nothing to set" "$(out x)" "rc 3"
eq "off: no code either" "$(out x --js)" "rc 3"
echo sign_in_tab=on > "$T/.local/config"
eq "this machine's setting wins" "$(out x)" "x
rc 0"
for a in "" " " --js "x --css" "x --js y" "--clear x"; do
  # shellcheck disable=SC2086
  if [ -z "${a# }" ]; then r=$(out "$a"); else r=$(out $a); fi
  eq "usage: '$a'" "$r" "rc 2"
done

if command -v node >/dev/null 2>&1; then
  A='quo"te\ </script> ${x}'
  "$TAB" "$A" --js > "$T/set.js"; "$TAB" second --js > "$T/second.js"; "$TAB" --clear > "$T/clear.js"
  eq "the code is one line" "$(cat "$T/set.js" "$T/clear.js" | wc -l | tr -d ' ')" 2
  r=$(node - "$T" "$A" <<'JS'
const fs = require('fs'), [, , d, a] = process.argv, code = (f) => fs.readFileSync(`${d}/${f}.js`, 'utf8');
let tick = null;
const page = (title) => { tick = null; globalThis.window = {}; globalThis.document = { title }; };
globalThis.setInterval = (f) => { tick = f; return 1; }; globalThis.clearInterval = (t) => { if (t) tick = null; };
const run = (f) => (0, eval)(code(f)), bad = [];
const is = (n, got, want) => { if (got !== want) bad.push(`${n}: ${got}`); };
page('Site'); is('set', run('set'), a);
document.title = 'Site 2'; tick(); is('held when the site changes it', document.title, a);
is('another account', run('second'), 'second'); tick(); is('and held', document.title, 'second');
is('clear gives the newest title of the site', run('clear'), 'Site 2'); is('and stops holding', tick, null);
is('clear twice', run('clear'), 'Site 2');
page('Next'); is('clear on a page never named', run('clear'), 'Next');
is('as a function', eval(`() => ${code('set')}`)(), a);
console.log(bad.join('; ') || 'ok');
JS
)
  eq "the code in a page" "$r" ok
else echo "sign-in-tab: no node, the JavaScript is not tested" >&2; fi

echo "sign-in-tab: $PASS passed, $FAILN failed"
[ "$FAILN" = 0 ]
