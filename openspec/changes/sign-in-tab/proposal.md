## Why
An owner who comes back to several open browser tabs cannot tell which account each page wants. Agents also asked for a sign-in on a page that had never opened, or on one where they were signed in already.

## What Changes
- HOME-601: before an agent asks the owner to sign in, it proves that the page is open, tries to sign in itself, and names the tab after the account. `scripts/sign-in-tab` gives the title and the JavaScript that sets, holds and clears it. `sign_in_tab` turns it off, `sign_in_tab.title` changes the text.

## Settled points
- The default title is the account alone. A tab shows only the first characters of its title, so any word before the account hides a part of it, and an account needs no translation.
- Plain JavaScript, no browser or tool named: homes use different ones. Where none can run it, the step is skipped and the question still names the account.
- It is a setting, not a recommendation: a configured home turns recommendations off by default, and this is on by default.

## Impact
- A home that takes this release has it on without a new line in `home.config`.
