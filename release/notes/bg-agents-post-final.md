bump: patch
### Fixed
- `term.sh finished`, `close` and `park`: background agents ("Waiting for N background agents") now keep a tab; "← N agents" alone does not. A session that got new work after its final record (a new prompt, an answer other than the read word, an agent started, a session file that says busy) is `keep:post-final`; when that cannot be read, `unsure:post-final`. Before, such a tab read `closable` and `close` typed `/exit` into it.
