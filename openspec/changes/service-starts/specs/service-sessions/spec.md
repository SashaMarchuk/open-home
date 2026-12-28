## ADDED Requirements

### Requirement: HOME-602 A service says when it starts
A declaration MAY hold `start:` with `home`, `manual`, `ask`, `every <n>m|h|d` or `daily HH:MM`; without it the value SHALL be `home`. `scripts/service plan` SHALL print one line per service with what to do now and SHALL start nothing itself. A `manual` service SHALL start only on the owner's word, an `ask` one only after the owner's yes. A service SHALL keep its reserved tools while it is down in every start mode, and the refusal SHALL say to ask the owner to start a `manual` or `ask` one; the ask tool passes then, as in HOME-574. A wrong value SHALL be named and the file not used.

#### Scenario: No start line
- **WHEN** a declaration made before this release is read
- **THEN** it starts with the home, and its reserved tools stay refused while it is down

#### Scenario: A manual service that is down
- **WHEN** another session calls a tool that service reserves
- **THEN** the tool is refused, and the text says to ask the owner whether to start the service

#### Scenario: Needed
- **WHEN** the work at hand matches the `when:` line of an `ask` service
- **THEN** the owner is asked once whether to start it

### Requirement: HOME-603 A service runs in what the home uses
`run:` SHALL be `terminal`, `subagent` or `cloud`, with `services.run` and then `terminal` as the default. `scripts/service brief <name>` SHALL print the whole prompt of one that is not a terminal. Such a service SHALL work without the terminal helpers, and take no messages. A declaration with `tools:` for one SHALL be named as broken and not used.

#### Scenario: No terminal helpers
- **WHEN** a home without terminal helpers declares one service with `run: subagent` and one with `run: terminal`
- **THEN** `plan` starts the first and skips the second with the reason

### Requirement: HOME-604 Scheduled services
`plan` SHALL print a scheduled service as due when its interval has passed since its last start, or when its last daily time has passed without a start, and otherwise print its next time. Several missed times SHALL give one start. A due service whose session is open SHALL get a message, not a second session. The orchestrator SHALL run `plan` again at the earliest next time.

#### Scenario: The home was closed at the time
- **WHEN** the orchestrator starts at 08:00 and a `daily 09:30` service did not run yesterday
- **THEN** it is due now, once
