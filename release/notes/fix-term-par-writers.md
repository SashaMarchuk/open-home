bump: patch
### Fixed
- term.sh locks (registry, freeze, autoclose) hold on systems whose `mkdir` can report success to two processes at once, such as uutils on Ubuntu 26.04: a lock is taken only by creating its pid file. This ends the flaky "12 parallel writers" test (home#153).
