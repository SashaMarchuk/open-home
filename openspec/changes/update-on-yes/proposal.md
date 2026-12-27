## Why
The README said that nothing updates by itself, but the `orchestrate` skill took every new release before the queue and pushed it, with nobody shown the change. A release holds scripts and hooks that run on the person's computer and skills the assistant obeys, so one bad release would have reached every home unseen. A new person also had no short answer to "how do I hear about updates and how do I take them".

## What Changes
- HOME-590: a newer release is a notice. The `base-update` skill runs only when the owner asks, shows what changes and takes the release on their yes.
- HOME-591: `scripts/base-update` enforces it: it asks at a terminal, and elsewhere refuses without `--reviewed <commit>`, which must be the release's commit.
- HOME-592: a release is recorded the first time a home sees it. One that later points to another commit is refused and reported (`SWEEP base-moved`); one the base removed is not offered.
- README Quickstart, "Take base updates" and the closing message of `configure` say how updates reach a person.
- HOME-050, HOME-053, HOME-479 and HOME-031 change to match.

## Settled points
- No setting takes releases without a yes. Skills and rules are as able to do harm as scripts, so a "text only" mode would not be safe either.
- No issue is opened per release: the session notice and GitHub's own release notifications cover it, and frequent patches would fill the issue list.

## Impact
- A script or agent that ran `scripts/base-update` without a terminal now has to run the dry run first and pass `--reviewed`. A home on an older release takes this one with its old command.
