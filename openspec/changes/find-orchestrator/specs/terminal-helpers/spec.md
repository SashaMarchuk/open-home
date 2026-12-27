## ADDED Requirements

### Requirement: HOME-549 One lookup for a home's live orchestrator
`term.sh orchestrator` SHALL print one line `<tty> <pid> <session id> <title>` per live claude or codex tab whose session id, or whose `moved_from` id after `/clear`, is the session id of an open registry entry with role `orchestrator` and this home's folder, whatever tty the entry records, and exit 0. With no such tab it SHALL print `none`, then one `unregistered <tty> <pid> <session id|-> <title>` line per live session in this home's folder that no registry entry names (the caller excluded), and exit 1, but only after two reads of the live tabs in a row found none. When the tabs, the processes (read and checked for each survey it decides on) or the registry cannot be read it SHALL exit 3 and never print `none`. It SHALL write nothing and type nothing.

#### Scenario: Resumed by hand in another tab
- **WHEN** the orchestrator's entry is lost and its session id runs in another tab
- **THEN** that tab's tty, pid and session id are printed and exit is 0

#### Scenario: Unreadable tabs
- **WHEN** the terminal's tabs cannot be read
- **THEN** exit is 3 and `none` is not printed

### Requirement: HOME-550 The orchestrator records itself
`term.sh orchestrator --claim` SHALL record the calling session as this home's orchestrator: an adopted entry with role `orchestrator`, taking over a lost or closed entry of the same session, typing nothing. Before it records anything it SHALL mark lost every open entry whose tab and process are gone, as `term.sh reconcile` does, and print those `LOST` lines on stderr only. It SHALL refuse with exit 3 when the caller's tab cannot be told, runs outside this home's folder, or is registered with another role, and change nothing then.

#### Scenario: A worker's tab
- **WHEN** a registered worker runs `orchestrator --claim`
- **THEN** exit is 3 and its entry keeps role `worker`

#### Scenario: After a reboot
- **WHEN** the orchestrator's entry is still open on a dead tab, tty and PID, and the same session runs in a new tab that runs `orchestrator --claim`
- **THEN** exit is 0, the entry names the new tab, tty and PID with role `orchestrator`, and stdout holds only the orchestrator line
