## ADDED Requirements

### Requirement: HOME-619 A fresh reader before a question is stored
Before a question is stored or goes into a voice interview, a reader that has seen nothing of the work SHALL play the owner over its text and list every point where the owner would have to ask back. The session SHALL find each point that can be found without the owner and write it into the question, SHALL say in the context what it could not find, and SHALL NOT leave such a point for the owner to discover.

#### Scenario: Things without names
- **WHEN** a question asks about "the two stopped servers" and a file names them
- **THEN** the question names both servers before it is stored

#### Scenario: No subagent on this surface
- **WHEN** no fresh reader can be started
- **THEN** the session makes the same pass itself
