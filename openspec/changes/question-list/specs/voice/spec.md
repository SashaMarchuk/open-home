## ADDED Requirements

### Requirement: HOME-581 An interview is found by its code
`scripts/voice-collect --find <code prefix>` SHALL list the voice chats whose pasted text, typed or turned into an attachment, starts with an interview code, plain and compressed records alike, with the turns each code covers. A chat SHALL count as live until all its voice sessions are closed and its record was quiet for 15 minutes; a voice session that never closed SHALL stop counting after two hours of silence. A record that cannot be read SHALL be reported.

#### Scenario: A second voice session in one chat
- **WHEN** the first voice session is closed and a second one is open
- **THEN** the interview is live

#### Scenario: A session that only names the code
- **WHEN** a chat holds the code in the middle of a message or in a printed text
- **THEN** it is not listed
