## ADDED Requirements

### Requirement: HOME-593 A new home says how updates reach it
The closing message of the `configure` skill SHALL say where new versions come from, that the assistant names a new one at the start of a session, and that nothing changes until the person asks, sees what is new and says yes. When the base is on GitHub it SHALL also say how to turn on GitHub's release notifications. It SHALL not offer or recommend unattended updates.

#### Scenario: A first-time person
- **WHEN** `configure` finishes
- **THEN** its summary answers "how do I hear about updates" and "how do I take one" in at most three plain sentences, and a base on GitHub adds one more
