bump: patch
### Fixed
- A launch whose new tab could not be read back at once finds that tab instead of asking you to run it again, so no session starts twice (HOME-613).
- A terminal that does not answer no longer holds a command for many minutes (HOME-613).
- `term.sh open ... --where` never runs `term.classify`, which can ask a model (HOME-613).
- A launch says on stderr when its place had no open window and a new one was made (HOME-612).
