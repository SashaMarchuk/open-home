bump: patch
### Changed
- The sweep reads the comments of all issues in batches instead of one call for each issue, so it fits the start report again. It reads every page of issues now, so the first run may name closed issues it never reached before (HOME-618).
- A slow sweep goes on in the background; the start report shows the last complete one with its time (HOME-618).
### Fixed
- `term.sh resume` refuses a session that runs already, and a resumed session is never matched to a tab whose brief only names it (HOME-615).
- `reopen` and `thaw` no longer say that no tab was opened, or tell you to resume, when a tab may be there (HOME-615).
- `launch.env` refuses names that would change the home, the account or the program of new sessions, and a bad value is found before a worktree is made (HOME-616).
- `term.sh close` accepts a final record that names the tab's session under another run id; a released run can claim its issue again (HOME-617).
- A failed read of comments is no longer reported as a missing final record, and a file the home added in a base folder is no drift (HOME-618).
