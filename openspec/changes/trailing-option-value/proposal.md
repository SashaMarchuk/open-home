## Why
A two-word option written last on the line without its value (`term.sh close <tty> --issue`) made `shift 2` fail. Bash then shifts nothing, so `$1` stays the option and the `while [ $# -gt 0 ]` loop spins at full CPU forever. One such call ran for 21 hours before anyone saw it. `home-log` did not spin but stopped with a bare "unbound variable" error and exit 1.

## What Changes
- `term.sh` (open, send, close, park, autoclose, resume) and `home-log` check that every two-word option has its value. A bare one at the end exits 2 with "`<option>` needs a value".
- The other scripts already checked this; a static test now holds every script to it.
- No requirement changes beyond the usage error every option already promised.

## Impact
- `scripts/term/term.sh`, `scripts/home-log`, `scripts/tests/term.test.sh`, `scripts/tests/run.sh` (new group `options`).
- No new key, nothing to do by hand.
