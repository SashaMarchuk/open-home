## ADDED Requirements

### Requirement: HOME-620 A running session and a launch variable are judged by what they are
`term.sh resume` SHALL refuse a session that runs already also when its id is not on the command line: by the session file of a Claude Code process, by the thread record of a Codex tab, and by the id after options of `codex resume`. `launch.env` SHALL also refuse names that run code when a shell or program starts, move the configuration folder or change the provider (`ENV`, `BASH_ENV`, `ZDOTDIR`, `NODE_OPTIONS`, `PROMPT_COMMAND`, `LD_*`, `DYLD_*`, `XDG_CONFIG_HOME`, `OPENAI_*`, `CLAUDE_CODE_USE_BEDROCK` and its like), and SHALL take a name that ends in `_TOKENS` with a number. When the last sweep failed, the start report SHALL give the time of the findings it shows.
`term.sh` SHALL write the time and the hash of each text it types to `typed.log` next to the machine's layout file, with the word `dialog` for a dialog, and to `.local/typed.log` only when the first cannot be written.

#### Scenario: Started without an id
- **WHEN** a session was started as plain `claude` and its session file names the id
- **THEN** `resume` of that id exits 3 and names its tab

#### Scenario: A token limit
- **WHEN** `launch.env` holds `CLAUDE_CODE_MAX_OUTPUT_TOKENS=64000`
- **THEN** it is exported in each new tab
