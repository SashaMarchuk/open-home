bump: patch
### Fixed
- Pane moves use iTerm2's new `async_move_session_beside` call when the iterm2 module (2.33 or later) and iTerm2 support it; the deprecated call stays as the fallback.
