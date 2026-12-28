## ADDED Requirements

### Requirement: HOME-601 A page that waits for the owner's sign-in names its account
Before it asks the owner to sign in to a page, an agent SHALL prove that the page is open and open it again when it is not, and SHALL try to sign in itself. It SHALL then give the tab the title `scripts/sign-in-tab <account>` prints, by default the account alone, until the sign-in is checked. `sign_in_tab.title` SHALL replace the text, with `{account}` for the account; `sign_in_tab=off` SHALL turn it off. Where the browser or its tool cannot set a title, the step SHALL be skipped.

#### Scenario: Nothing configured
- **WHEN** neither key is set
- **THEN** the title is the account, with no other word

#### Scenario: The site changes its title
- **WHEN** the site sets another title while the page waits
- **THEN** the tab shows the account again, and `--clear` gives the site's newest title back

#### Scenario: Turned off
- **WHEN** `sign_in_tab=off`
- **THEN** `scripts/sign-in-tab` prints nothing, exits 3, and the tab keeps its own title

#### Scenario: A blank page
- **WHEN** the page did not open
- **THEN** the agent opens it again and does not tell the owner that it is open
