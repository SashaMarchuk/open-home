bump: minor
### Added
- A page you must sign in to: the agent first proves that it opened and tries to sign in itself, then names the browser tab after the account to use (`scripts/sign-in-tab`). On by default where the browser allows it; `sign_in_tab.title` changes the text and `sign_in_tab=off` turns it off (HOME-601).
