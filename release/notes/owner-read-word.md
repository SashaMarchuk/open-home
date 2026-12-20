bump: major
### Changed
- The read word that closes a finished session is "Read it" in every owner language until the home sets `term.read_word` (in `home.config`) or one person sets it for themselves (in `.local/config`). The base text holds no word of one owner's language. The close-signal tests cover a non-ASCII word set in `.local/config`.
### Fixed
- Base text holds no owner-language words, no company name and no term the publish guard refuses: the restart skill's trigger list, four OpenSpec proposals and one spec scenario are reworded.
### Do by hand
- A home whose owner answers in another language and used the old built-in word sets it once: `term.read_word=<the word>` in `home.config` (the whole home) or `.local/config` (one person). Without it the read word is "Read it", and the old word no longer closes a tab.
