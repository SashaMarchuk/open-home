bump: patch
### Fixed
- `term.sh` and `home-log`: a two-word option written last without its value (`close <tty> --issue`) now exits 2 with "needs a value". Before, `term.sh` looped at full CPU forever and `home-log` stopped with "unbound variable".
