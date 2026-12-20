## Why
A claim whose session died blocks its task: `home-log start` refuses it, and the base text for a dead claim had three gaps. Its liveness test named `term.sh state` printing `gone`, which happens only while the tab is still open, so the listed checks could never all hold at once. It did not say who may take a claim over, so an unattended review once released claims in another home. And the 6-hour report fired for healthy long-running sessions, while a takeover needs a day of silence.

The owner set the rules: a stale claim may be taken over after one day by default, configurable; a takeover resumes the session on its own account, or asks when the home's rules require another one, and never resumes under a different subscription; it never touches a task that waits on the owner or a tab with an unsent draft. Who may take over, what "no active terminal" means, whether the early report is needed and where this lives were decided by independent analyses and debates (the owner's method).

## What Changes
- One key, `sweep.stale_hours`, now default 24, is both the age the sweep reports and the age from which a takeover may happen; `0` turns both off.
- Only the home's orchestrator takes a claim over (resume or release). The sweep, workers and other homes only report; a session the owner names, with its issues, is the one exception.
- Before the two signals: the issue is the home's own, carries no owner label, and its `runner:` line names this machine and a terminal surface. A line `no active home-log comment` (a session that ended without its final record) stays with the `needs-summary` repair.
- The two signals are read with `term.sh reconcile --dry-run` (`PLAN lost`: tab and process gone); a tab left on a bare shell counts as gone only when its screen is an empty prompt. A signal that cannot be read makes the claim unknown, never a takeover; an unknown claim goes to the owner as one question when that task is next asked for.
- Resume only on the account the session was first launched under; otherwise ask, recommending a new session that reads the old transcript through a subagent's summary. A release keeps the dead run's id, resume line and last text in a `Takeover:` text.
- New recommendation `takeover`: take dead claims over at session start without asking and name each in the status. Off: name them and act on the owner's word.

## Impact
- `scripts/home-sweep`, `scripts/configure`, `templates/home.config`, `templates/answers.example`, tests.
- `.claude/skills/orchestrate/SKILL.md` section 2, `recommendations.md`.
- A home configured earlier keeps the value written in its `home.config` (6): set it to 24 to follow the new default.
- No new script verb, no new `SWEEP` kind, no takeover from CI.
