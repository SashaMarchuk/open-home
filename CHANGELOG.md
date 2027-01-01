# Changelog

Every release of the base, newest first. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the versions follow [Semantic Versioning](https://semver.org/): a major release asks you to do something by hand and says what under "Do by hand".

Take a release into your home with `scripts/base-update` (see "Take base updates" in the README).

## [1.32.0] - 2027-01-01

### Added
- Before a question is stored or goes into a voice interview, a fresh reader plays the owner and names every open "which one, whose, who". What can be found is found and written in, so the owner is asked only what the owner alone knows (HOME-619).

### Changed
- `term.sh` keeps the times and hashes of what it types in one file for all homes of a computer (`typed.log` next to `term.conf`), so the question check also leaves out what a home typed that this one does not name (HOME-622).
- `scripts/questions check --days N` makes at most 50 model calls; the next one goes on from there (HOME-622).

### Fixed
- `term.sh orchestrator` no longer prints "jq: Argument list too long" and no longer loses tabs when many or long command lines run: the process list is not passed on to every program any more, and a freeze hands its rows over on stdin (HOME-621).
- A tab whose line cannot be made is an error, never left out of the survey without a word (HOME-621).
- A part of the chats for which the model gives no usable answer no longer stops the question check for good. What comes after it is read at once; the part is read again in smaller pieces, and after 3 tries its turns are left out, with a line in the output and in the log (HOME-622).
- The owner's own short answer in the ask tool is no longer ignored because a script typed the same word elsewhere that day (HOME-622).
- `term.sh resume` also finds a running session that was started without its id on the command line, and a Codex one with an option before the id (HOME-620).
- `launch.env` takes limits such as `CLAUDE_CODE_MAX_OUTPUT_TOKENS=64000`, and refuses names that run code at the start or change the provider, such as `BASH_ENV`, `ZDOTDIR` and `CLAUDE_CODE_USE_BEDROCK` (HOME-620).
- After a failed sweep the start report says from when the findings it shows are (HOME-620).
- The real tmux test passes in a repository with a long path (HOME-620).

## [1.31.3] - 2026-12-28

### Changed
- The sweep reads the comments of all issues in batches instead of one call for each issue, so it fits the start report again. It reads every page of issues now, so the first run may name closed issues it never reached before (HOME-618).
- A slow sweep goes on in the background; the start report shows the last complete one with its time (HOME-618).

### Fixed
- `term.sh resume` refuses a session that runs already, and a resumed session is never matched to a tab whose brief only names it (HOME-615).
- `reopen` and `thaw` no longer say that no tab was opened, or tell you to resume, when a tab may be there (HOME-615).
- `launch.env` refuses names that would change the home, the account or the program of new sessions, and a bad value is found before a worktree is made (HOME-616).
- `term.sh close` accepts a final record that names the tab's session under another run id; a released run can claim its issue again (HOME-617).
- A failed read of comments is no longer reported as a missing final record, and a file the home added in a base folder is no drift (HOME-618).

## [1.31.2] - 2026-12-28

### Changed
- `home-log answer --source chat:` takes only what the owner said with the ask tool or by voice, in a session of this home's folders, and only for the person asked. Typed words are refused: in the record an agent's typing looks the same as the owner's. The check marks them as unclear at most (HOME-607, HOME-608).
- In a home where questions name a person (`For`), the check reads only those of `questions.me` and those without a name (HOME-607).

### Fixed
- `questions.check=off` holds for every `scripts/questions check`, `--days` too (HOME-607).
- Two checks at the same time no longer pay twice or mark twice (HOME-607).
- One very large message no longer stops the check for good; parts that were read are not paid for again, and one hourly check makes at most 10 model calls (HOME-607).
- An answer of the model can no longer imitate the script's own output (HOME-607).
- `QUESTIONS.md` is written only when git ignores it (HOME-605).
- `term.sh` keeps a time and a hash of what it types in `.local/typed.log`, so the check leaves it out (HOME-614).

## [1.31.1] - 2026-12-28

### Fixed
- A launch whose new tab could not be read back at once finds that tab instead of asking you to run it again, so no session starts twice (HOME-613).
- A terminal that does not answer no longer holds a command for many minutes (HOME-613).
- `term.sh open ... --where` never runs `term.classify`, which can ask a model (HOME-613).
- A launch says on stderr when its place had no open window and a new one was made (HOME-612).

## [1.31.0] - 2026-12-28

### Added
- `launch.env`: variables exported in every tab `term.sh` opens or resumes, set once for all homes in `~/.config/open-home/term.conf` or per home in `.local/config`. For example `CLAUDE_CODE_ARTIFACT_AUTO_OPEN=0` keeps Claude Code from opening the browser when a session publishes an artifact (HOME-613).

## [1.30.0] - 2026-12-28

### Added
- `term.sh open ... --where` prints the window a tab would open in and opens nothing. After each launch the tab's window is checked, and a wrong one is named on stderr (HOME-612).

### Changed
- A home with no window groups opens its tabs in a window of its own, named after the home, instead of the window in front (HOME-611).

### Fixed
- Tabs no longer open in a second or wrong window while other tabs open and close: the terminal is read in one consistent step, and a failed read stops the launch instead of counting as "no window" (HOME-609, HOME-610).
- A resumed Codex tab goes to its group's window, no longer to the window in front (HOME-611).

## [1.29.0] - 2026-12-28

### Added
- Service sessions say when they start (`start:` in `services/<name>.md`): with the home, by hand, when needed after asking you, or on a schedule (`every 6h`, `daily 09:00`). `scripts/service plan` tells the orchestrator what is due (HOME-602, HOME-604).
- A service can run as a subagent or a cloud session instead of a terminal (`run:`, or `services.run` for all of them), so a home without the terminal helpers can have services too (HOME-603).
- A service keeps the tools it reserves while it is closed, whatever its start mode; the refusal says to ask you to start a `manual` or `ask` one. Only a terminal service can reserve tools. A service without a `start:` line works as before (HOME-602, HOME-603).

## [1.28.0] - 2026-12-28

### Added
- `QUESTIONS.md` in the root of every home: the open questions to the owner and the archive of answered ones, each with context and references. It is a copy of the question comments, made by `scripts/questions file` at session start and after each question and answer; git ignores it (HOME-605).
- A question can name something to look at on a screen (`Look: <link>`). Such questions stand apart and stay out of a voice interview (HOME-606).
- Once an hour the orchestrator checks with a small model whether an open question was answered in another chat of the home (`scripts/questions check`). It marks the question with the owner's words and closes nothing. Turn it off with `questions.check=off`; with an assistant other than Claude Code set `questions.check_command` (HOME-607).
- The weekly Dreams run reads the week again with a larger model and counts what the hourly check missed (HOME-607).
- `home-log answer --source chat:<session>@<time>` records an answer given in a chat, after checking the quote there (HOME-608).

## [1.27.0] - 2026-12-28

### Added
- A page you must sign in to: the agent first proves that it opened and tries to sign in itself, then names the browser tab after the account to use (`scripts/sign-in-tab`). On by default where the browser allows it; `sign_in_tab.title` changes the text and `sign_in_tab=off` turns it off (HOME-601).

## [1.26.1] - 2026-12-28

### Fixed
- Codex tabs: a tab that `term.sh resume` opened can be parked and closed again. After a resume Codex runs the session-start hook in its background server, with no tab, so the tab's thread id was not recorded; `resume` now records it. A tab with no matching record is still refused, and so is a resumed tab after `/new` (HOME-600).

## [1.26.0] - 2026-12-28

### Added
- After a compaction a session is told to read the rules, its skill and its own issue again. A worker in a code folder gets this too (HOME-595).
- `CLAUDE.local.md` and `AGENTS.local.md` count the same for every agent: the start report names the one the running agent does not read by itself (HOME-596). In a home made earlier, add both names to `.gitignore` before you use them.
- Order between tasks: `home-log depends <n> --blocked-by <m>` and `home-log new --blocked-by <m>` set GitHub's own "blocked by" link, also to an issue of another repository. The queue leaves such a task and `home-status` shows it as `waiting` until the other issue closes (HOME-597).
- `scripts/doctor` (or say "doctor"): checks that this home is set up right on this machine (tools, settings, hooks, GitHub, terminal, related homes), changes nothing and names the fix for each problem. It also finds a guard hook that is not wired into the home's `.claude/settings.json` (HOME-594).
- `term.sh backend` prints the terminal new tabs open in.
- `scripts/worktree`: a git worktree for one worker, with the ignored files it needs: the agents' local files, and what the repository's `.worktreeinclude` lists (HOME-598).

### Changed
- After a compaction the start report no longer runs its GitHub reads again.
- Codex: one new hook entry (`clear|compact`). It runs after you trust it once with `/hooks`; the entries you trusted stay as they are.
- A worker opened in a code repository works in its own worktree, `<repository>.worktrees/<home folder>-<issue>`, on a new branch. Turn it off with `worktree.workers=off`, or for one worker with `term.sh open ... --no-worktree` (HOME-598).

### Fixed
- Codex tabs: the input box of Codex 0.180 (drawn between two rules) is read, so `term.sh state`, `probe` and `send` work on it; its question about folder trust counts as a dialog (HOME-599).
- The README named iTerm2 as the only terminal and decisions as quotes; both are as in the releases since.

## [1.25.1] - 2026-12-28

### Fixed
- Two rules in `CLAUDE.md` that 1.25.0 made longer are short again, so a home close to the 16 KiB limit passes its checks. The meaning is the same.

## [1.25.0] - 2026-12-28

### Added
- The README and the end of `configure` say how you hear about a release and how you take it, with GitHub's release notifications as an option (HOME-593).
- A dry run lists the files that can run code and the files the assistant reads as instructions, and prints the command that takes exactly that release (HOME-591).

### Changed
- A new release is a notice only. The assistant no longer takes it on its own: it does so when you say "update from base", after it showed you what changes and you said yes (HOME-590).
- `scripts/base-update` shows the changes and asks you to type `yes`. Without a terminal it refuses unless `--reviewed` names the release's exact commit; a script of yours that ran it must run the dry run first (HOME-591).

### Security
- A home records each release the first time it sees it. A version that later points to other code is refused and reported at session start, and a release the base removed is no longer offered (HOME-592).
- A dry run runs no git hook of the release and writes through none of its links; a release with odd file names (not plain ASCII, or different only in case) is refused (HOME-591).

## [1.24.0] - 2026-12-28

### Added
- Dreams offers a standing approval for an action you keep approving: after three yeses in at least two sessions with the same limits and no "no" in between, as one question. Internal, reversible actions only; it is written down only after your yes to that question, never by merging the Dreams pull request (HOME-586).

## [1.23.0] - 2026-12-28

### Added
- One layout for every home on a machine: the file `~/.config/open-home/term.conf` holds the groups, window titles, role windows and layouts (nothing else); when it exists, every home places tabs by it, so all homes agree (HOME-560).
- `term.backend` (`iterm2`, `tmux`, `none`): where new tabs open. Unset: iTerm2 on macOS, else tmux, else none; with none, `open` says what to install and opens nothing (HOME-565).
- tmux as the terminal for any system and any terminal app: each window of the layout is one tmux session of the same name (`tmux attach -t '=General'`) (HOME-566).
- Linux and Windows (WSL): Linux ttys, `/proc` instead of macOS-only tools; `configure` turns the helpers on with tmux there (HOME-567).
- `scripts/term/TERMINALS.md`: which terminals work, and why the others are not driven directly.

### Fixed
- A tab opened in a folder no group names goes to its home's group, never into the window in front (HOME-561).
- Old place tags of other homes no longer pull tabs into the wrong window: one trust order for a tab's place, the same in every home (HOME-562).
- `regroup` from any home plans the same moves; a window keeps the place that holds most of its tabs and only the others move out (HOME-563).
- A misplaced tab never renames its window after its own place (HOME-564).
- With the machine's layout file, a freeze record goes to the home that froze the session.

## [1.22.3] - 2026-12-27

### Fixed
- `scripts/questions list` shows every open question. One that names another login (`For:`) than `questions.me` was left out without a word; now it stands last under its own heading, and the count line and the interview text say how many there are and for whom (HOME-583, HOME-584).

## [1.22.2] - 2026-12-26

### Fixed
- The text of a voice interview reads a newer comment out once, not under every question of the task, and not at all after a session reviewed the list (`scripts/questions prompt --reviewed`).

## [1.22.1] - 2026-12-26

### Changed
- The `questions` skill says what makes a question answerable by ear (an example, who does the work, what a no means), when `--work` is needed, and to close a task that is no longer real after its question is dropped.

### Fixed
- `home-log ask` keeps a list under `Options:` on its own lines.

## [1.22.0] - 2026-12-26

### Added
- `scripts/questions`: the home's open questions for the owner, read from GitHub each time (`list`), as one text for a voice interview (`prompt --copy`), and the interviews nobody collected yet (`pending`) (HOME-583, HOME-584, HOME-585).
- The `questions` skill: when to ask and how, how to review the list, open it, collect an interview and move old questions over. Say "questions" to a session.
- `home-log ask <n> --file <file>`: a question for the owner is a comment of its own, with context, the question and a recommendation; one file may hold many (HOME-576, HOME-577).
- `home-log answer <id>`: records the owner's answer with its source, drops a question with a reason, or puts it off (HOME-578, HOME-579, HOME-580).
- `voice-collect --find` lists the voice interviews that start with an interview code; `--check` proves that the owner said the quoted words (HOME-581).

### Changed
- Base only: `base-checks` runs each test file as its own parallel job.
- Base only: `base-checks` skips the tests when it already passed on the same files (a merge without other changes, a release tag), and a newer push to a branch stops the older run.
- `home-checks` no longer runs a second time for a pull request from the same repo: the push of its branch already checked the commit. Every push is still checked.
- The session-start report prints counts of questions, of this home and its child homes, and uncollected interviews, in place of issue titles (HOME-019).
- `CLAUDE.md` rules 3 and 5 and the skills store a question with `home-log ask`. Voice interviews use the open list; there is no separate package. An old one-line question still works; the skill's last section moves it over.
- `checkpoint --question` and `finish --question` post a question comment, and refuse an issue of another home. A question stays open through `finish` and `--release`; old one-line questions stay listed and can be answered (HOME-017).
- `term.sh finished` and `close`: a stored question no longer keeps a finished tab open. `park` does not store the read question of a finished run. A resumed run whose question was answered is told to read the answer (HOME-582).
- `home-log` no longer reports success when GitHub refused to take a label off; it exits 6, and the same command again finishes the step.

### Security
- A pull request from a fork never runs on the runner named by `HOME_RUNNER`; it uses GitHub-hosted `ubuntu-latest`.

## [1.21.0] - 2026-12-24

### Added
- The `home-checks` and `home-sweep` workflows run on the runner named by the repository variable `HOME_RUNNER` (a JSON label list such as `["self-hosted", "linux"]`), so a home can use its own runner instead of GitHub-hosted minutes. Unset, they run on `ubuntu-latest` as before.

### Fixed
- `term.sh finished`, `close` and `park`: background agents ("Waiting for N background agents") now keep a tab; "← N agents" alone does not. A session that got new work after its final record (a new prompt, an answer other than the read word, an agent started, a session file that says busy) is `keep:post-final`; when that cannot be read, `unsure:post-final`. Before, such a tab read `closable` and `close` typed `/exit` into it. Commands that start no work (`/exit`, `/login`), a `/compact` summary and the events of a monitor that `term.close.pass_work` lets pass (the passive artifact monitor by default) are no new work; a Workflow's agents are. The read word is `term.read_word`, else "Read it", as the close-signal hook reads it.
- `bash-guard` no longer asks about a kill of a process the session started itself with `cmd &` in a Bash call and whose PID that call printed (`echo $!`). Once that shell ends, the process hangs under PID 1, init or launchd and could not be traced, so unattended workers stood on a dialog nobody answered. It now passes when the session's own transcript holds the Bash call that started it: the call's command holds the process's arguments, its result prints that PID, and the process started between the call and its result. Without that evidence it is asked about (Claude Code) or refused (Codex) as before. The ask and refusal texts say to start such a process with run_in_background and stop it with TaskStop, or to print its PID in the call that starts it.

## [1.20.0] - 2026-12-22

### Added
- Service sessions: a home can declare separate, named sessions with one function each (`services.dir`, one `services/<name>.md` each), and every other session is told their names and functions at start and gives them that work with `scripts/service send`; the answer comes back to the sender. Without the setting nothing changes (HOME-572, HOME-575).
- A tool a service session reserves (`tools:`; the ask tool or MCP tools) is refused in every other session, with the way to send the work. The ask tool passes while its session is not live (HOME-574).
- `term.sh open <home> --role service --name <name>` opens one; a name has one live session, and a replaced session is not resumed, thawed or adopted. Two share a tab by default (HOME-573).

### Changed
- `term.sh resume` reads the entry again under the registry lock, so two resumes of one session at the same moment open one tab (HOME-573).
- A home that wants service sessions adds the `AskUserQuestion|mcp__.*` entry of `templates/settings.json` to its `.claude/settings.json`; a home that does not needs nothing (HOME-574).

## [1.19.0] - 2026-12-21

### Added
- The `repo-hygiene` skill: `scan.sh` flags quoted words, attribution, session ids, private paths and text in another script in a staged change or a whole repo, and the skill says how to clean a repo of them. Optional `hygiene.names` and `hygiene.private_paths` add names and paths to flag (HOME-552).
- Taking over a stale claim: only the orchestrator, only on this machine, never a claim that waits on the owner, both signals read with `term.sh reconcile --dry-run`, resume only on the session's own account, and a release keeps the dead run's record (HOME-551).
- Recommendation `takeover`: dead claims are taken over at session start without asking and named in the status. A home with no `rec.default` gets it on; `rec.takeover=off` turns it off.

### Changed
- The `decide` skill and `templates/DECISIONS.md` record a decision as `Decision:` (the final rule in professional English) and `Source:` (the issue), with no `Quote:` or `Gloss:`. A `DECISIONS.md` whose own Entry format keeps quotes still gets them (HOME-021).
- A finished session whose issue keeps the owner label stays open: `term.sh close` refuses it and autoclose keeps it until the question is answered or cleared.
- The read word that closes a finished session is "Read it" in every owner language until the home sets `term.read_word` (in `home.config`) or one person sets it for themselves (in `.local/config`). The base text holds no word of one owner's language. The close-signal tests cover a non-ASCII word set in `.local/config`.
- `sweep.stale_hours` defaults to 24 and is also the age from which a takeover may happen; `0` turns both off (HOME-008). A home configured earlier keeps the value in its `home.config` (6): set it to 24 to follow the new default.

### Fixed
- `term.sh orchestrator --claim` marks dead entries lost first, as `term.sh adopt` does. After a reboot it no longer exits 3 on the orchestrator's own entry left open on a dead tab; the entry follows the live tab (HOME-550).
- `home-log finish` keeps an open question stored before it (`checkpoint --question`) or given with `finish --question`: the final comment still shows it and the closed issue keeps the owner label. Before, finish erased it, so a worker's question asked while the owner was away vanished from every owner view (HOME-005, HOME-017). `finish --clear-question` or the owner's answer removes it; `--release` still clears it.
- The owner views list such closed questions: session-start after the open ones, marked `(closed)`; `home-status` as `question #<n> <title> (closed)`; `home-sweep` as `SWEEP question-closed <repo>#<n>` (HOME-019).
- term.sh locks (registry, freeze, autoclose) hold on systems whose `mkdir` can report success to two processes at once, such as uutils on Ubuntu 26.04: a lock is taken only by creating its pid file. This ends the flaky "12 parallel writers" test (home#153).
- Base text holds no owner-language words, no company name and no term the publish guard refuses: the restart skill's trigger list, four OpenSpec proposals and one spec scenario are reworded.
- The orchestrate text for a dead claim named `term.sh state` printing `gone`, which needs an open tab; the checks could never all hold at once.
- `term.sh` and `home-log`: a two-word option written last without its value (`close <tty> --issue`) now exits 2 with "needs a value". Before, `term.sh` looped at full CPU forever and `home-log` stopped with "unbound variable".

### Security
- The orchestrator treats a comment on an issue with the owner label as the owner's answer only when the owner wrote it (the account the home uses, or an owner account the home's rules name); a comment by anyone else is never relayed or acted on (HOME-018).

### Do by hand
- A home whose owner answers in another language and used the old built-in word sets it once: `term.read_word=<the word>` in `home.config` (the whole home) or `.local/config` (one person). Without it the read word is "Read it", and the old word no longer closes a tab.

## [1.18.0] - 2026-12-19

### Fixed
- Pane moves use iTerm2's new `async_move_session_beside` call when the iterm2 module (2.33 or later) and iTerm2 support it; the deprecated call stays as the fallback.

## [1.17.0] - 2026-12-16

### Added
- `term.sh orchestrator` finds a home's live orchestrator, also one resumed by hand in another tab, and says `none` only when it truly checked; `--claim` records the calling session as the orchestrator, and the orchestrate skill runs it at each session start (HOME-549, HOME-550).

### Changed
- The term test with 12 parallel writers prints what a writer without a tty or pid said, so the rare CI failure (home#153) names its cause.

### Fixed
- `scripts/configure` run again in a configured home keeps what the home wrote by hand and names it: rules and headings of its own in the home section of `CLAUDE.md`, `home.config` keys the answers do not set (such as `units.dir`) and hand-set values of keys the answers leave out (HOME-038).
- `scripts/configure` deletes base-only paths only on a first run; in a configured home it keeps a file of the home's own there (a root `openspec/`, for example) and names it (HOME-075).
- Workers reported "no live orchestrator" while it ran: the orchestrate skill now reaches another home's orchestrator only through that lookup, never through `survey` or tab titles.
- The session-start hook makes `.local/` on a fresh clone, so its sweep and due reports show, and says in one line when `gh` cannot read the home's issues (HOME-070).
- `scripts/home-sweep` prints `SWEEP gh-failed <repo> <error>` when it cannot read the issues, instead of an empty report (HOME-008).
- `scripts/checks/run` says when the boundary or private-value check was skipped because its file is not on this machine (HOME-066).
- `scripts/tests/gh.test.sh` passes inside a home too (it runs from its temporary folder).
- README: `term.sh regroup` moves tabs when `term.iterm_python` is set; the old line said it moves nothing.

## [1.16.2] - 2026-12-15

### Changed
- A new home's starting wiki (`wiki/index.md`) explains in plain words when to make another home, why the personal home holds only links to the others, what units are and their cost, and where your own topic skills live (in this home, or outside any home when several homes need them).
- `configure` recommends, inside the purpose question, one area per home, with each other area getting its own home later.
- README: the same guidance under "Two kinds of home" and in "Your own rules and settings".

## [1.16.1] - 2026-12-12

### Changed
- The README opens with a short first screen: one sentence, a checks badge, a diagram, a three-step quickstart, a Claude Code / Codex table and a glossary. The long reference parts fold open on click. New base-only files: `CONTRIBUTING.md`, `SECURITY.md` and the social preview image `docs/social-preview.png`. Homes get nothing new.

## [1.16.0] - 2026-12-12

### Changed
- The repo is renamed from `home-base` to `open-home`. GitHub redirects the old web links, clones, `git fetch` and the API, so nothing breaks and nothing must be done by hand. Optional: point a home at the new name with `git remote set-url base <the open-home URL>` and the same URL as `base.url` in `home.config`. The README, LICENSE, examples and tests use the new name.

## [1.15.0] - 2026-12-12

### Added
- The `restart` skill: restart an orchestrator in a fresh session with nothing lost. A short handoff, every cron re-created once, watches re-armed and peers told the new address; the new session then closes the old tab (HOME-548).

## [1.14.0] - 2026-12-12

### Added
- `term.sh close --stop-tasks`: ends a finished session together with its crons, shells and monitors. Without it, close answers Claude Code's exit dialog with "Stay" and names what still runs (HOME-545).
- `term.close.pass_work`: background work that may stop with a finished session. The default is a passive artifact monitor, so a tab that published an artifact closes after the read answer (HOME-545, HOME-546).

### Fixed
- close no longer leaves Claude Code's "Background work is running" dialog open and waits on a process that cannot end; freeze keeps such a tab (`kept:background`), since a resume does not bring stopped crons back (HOME-545).
- A Codex tab gets its thread id even though Codex runs the session-start hook with no tab: from the one thread of its folder whose title the tab shows (HOME-547).

## [1.13.0] - 2026-12-11

### Added
- Session layout per place: `term.layout`, `term.role.<role>.layout` and `term.group.<g>.layout` in `.local/config`. A value is `tabs`, or `grid:<C>x<R>` for panes of one tab, filled row by row, with the next tab when a tab is full. Open, resume, reopen, thaw and regroup place sessions by it (HOME-540, HOME-541; home#219).
- `term.order=open|home-first|tree`: reopen and thaw launch in the order of the homes tree (`home-tree.md`), and tabs are sorted by it (HOME-542).
- regroup moves one pane out of a split tab, and into its place's grid (HOME-543). `iterm-move.py --pane`, `scripts/term/iterm-layout.py`.

### Changed
- The default layout is `grid:4x2`: up to 8 sessions of a place on one screen, then the next tab. `term.layout=tabs` keeps the old behaviour. A new window for a grid fills the screen. A session with no place is tagged `general` (HOME-544).

### Fixed
- A tab created a moment ago is tagged with its place again after a short wait, instead of being left untagged (iTerm2 lists it only after a delay).

## [1.12.1] - 2026-12-11

### Fixed
- A generic name recorded for a session ("Chat", the command's or a shell's name) no longer names its tab: an orchestrator gets its default name `Orchestrator · <home>` again, an adopted tab none. Seen live after 1.12.0: the home orchestrator's entry held "Chat" (HOME-539).

## [1.12.0] - 2026-12-11

### Added
- Every session open names its window and tab: open, resume, reopen and thaw set the window's title to its group's name (`term.group.<g>.title` in `.local/config`, or the role's window name) and fix a wrong one; the tab shows the session's name, set by a one-shot check only when the agent does not show it (a resumed tab that shows "Chat"). Through the iTerm2 Python API (`term.iterm_python`), typing nothing, no daemon (HOME-535, HOME-536).
- A group with no title is named once by the cheapest model of `launch.command` (`scripts/term/name-window`; `term.name_window` names another command, `off` none) and the name is kept in `.local/window-titles.json` (HOME-537).
- `term.sh names [--dry-run]` checks and fixes the names of this home's live tabs and their windows; `regroup` runs it after its moves (HOME-538).
- `adopt` keeps a tab's own title as its name, so `reopen` brings it back under that name (HOME-539).

### Changed
- `survey --json` gives a title set on the tab as the tab's title.

## [1.11.0] - 2026-12-10

### Added
- The owner's read answer closes a finished session by itself: a new hook (`scripts/hooks/close-signal`, Claude Code and Codex) marks the session when the owner picks or types the read word after the run's final record, and at the end of that turn starts a one-shot `term.sh autoclose` that closes the tab through `close` (every check, the box probe). No daemon, nothing for the model to remember. Codex runs its hooks in a background app-server with no tab, so for Codex the closer finds the one Codex tab in that folder whose screen shows both the thread's name and the turn's last reply, and never relabels a tab recorded for another thread. A prompt after the read answer cancels the closer (HOME-530, HOME-532).
- `home-log finish` records the time of the final record in `.local/finished/<run>` (HOME-531).
- `term.sh open` gives Claude Code workers in any folder the close-signal hooks through `--settings` (HOME-533).
- `term.sh finished --json` gives `minutes` since the session's status changed; the orchestrator escalates a tab blocked for `term.escalate_after` minutes (HOME-534).
- Sessions the owner opens by hand in the home get the hook once `.claude/settings.json` holds the new `PostToolUse`, `UserPromptSubmit` and `Stop` entries of `templates/settings.json` (base-update names the change; without them those tabs keep the orchestrator's `finished --probe` path). Codex asks once per home to trust the two new hooks ("Hooks need review").

### Fixed
- `adopt` (and park or close with `--adopt`) records a session started with `--resume <id> --fork-session` under its new id from the session file, not the id it was forked from.
- A screen read that iTerm2's AppleScript fails once while it redraws is read once more before the tab counts as gone, so a probe no longer leaves its `x` behind on that error.

## [1.10.1] - 2026-12-10

### Fixed
- Rule 10 in `CLAUDE.md` says the box-probe rule in one sentence; the detail stays in the orchestrate skill. 1.10.0 grew the base block by 550 bytes and pushed a full home's `CLAUDE.md` over the 16 KiB check (HOME-522).

## [1.10.0] - 2026-12-10

### Added
- `term.sh finished --probe`: a finished tab whose only doubt is text in its box gets the box probe, so a Claude Code suggestion reads `closable` (was `unsure:box`) and a real draft `keep:draft`; plain `finished` stays read only. The orchestrate skill runs `finished --probe` (HOME-525).

### Changed
- `term.sh state` prints `text` instead of `draft` for text in a session's input box: only `term.sh probe` (one `x` typed and read back) may call it a draft. Rule 10 and the orchestrate skill: no question to the owner and no erase over box text before the probe; `box=unsure` stays unproven text (HOME-522).

### Fixed
- `term.sh probe` prints `box=unsure` on every refusal, and `freeze` reports an unproven box as `kept:unsure`, not `kept:draft` (HOME-522).

## [1.9.0] - 2026-12-09

### Added
- `term.sh probe <target>`: types one `x` into a tab's input box, reads it back and says what the box held: `box=empty`, `suggestion`, `draft` or `unsure` (home#188).
- Every probe is written to `.local/box-log.jsonl`, and a draft's text to `.local/drafts/`, so you always know what a closed tab's box held. `close` and `park` print `box=...`, and `park` writes it to the issue (home#188).
- Tabs carry their place: `term.sh open`, `resume`, `thaw` and `reopen` tag each new iTerm2 tab with its place (a session variable, nothing is typed), and every home reads it. An orchestrator another home opened now counts as an orchestrator, not by its folder (HOME-507).
- `term.sh regroup` moves tabs into their group's window when `term.iterm_python` in `.local/config` names a Python with the `iterm2` module (iTerm2's Python API on). It reads each tab first and never moves a busy tab, one with background work or a draft. `--all` also sorts tabs this home did not open. Without the key it prints the plan as before (HOME-508).
- Layout keys: `term.role.orchestrator.first=on` puts an orchestrator first in its group's window; `term.classify=<command>` picks the group of a folder no group names (any wrong answer keeps `general`) (HOME-509).

### Changed
- `send`, `close`, `park` and `freeze` probe the box every time, an empty box too. A draft, or a box that does not read back as expected, refuses with exit 3 and prints `draft: <text>`; the backspace is typed only when the `x` was seen (home#188).
- `term.sh state` exits 3 when it prints `draft`, so `state && close` never runs past text in the box (home#188).

### Fixed
- Codex tabs: a running Codex turn shows no marker on screen, so the box probe now reads the thread's rollout log and types nothing while a turn runs or when that log cannot be read (home#188).
- `park` with a dialog open probes the box under the dialog after the Esc; a draft there keeps the session (home#188).
- Codex tabs: the input box (`›`) and Codex dialogs (`enter confirm · esc skip`) are read; before, every Codex box read as missing. A Claude Code draft taller than its box (`↑ N more`) reads as text, not as no box (home#188).

## [1.8.1] - 2026-12-09

### Fixed
- The base block of `CLAUDE.md` grows by 6 bytes in 1.8.x, not 37, so a home near the 16 KiB limit still passes `scripts/checks/run` (the `todo` skill stays listed under "How to work"; `scripts/home-due` is described in its own header and the README).

## [1.8.0] - 2026-12-09

### Added
- TODO capture: the `todo` skill saves a "for later" item at once (label `todo`, optional `Due:` date) and asks only after the save (HOME-507).
- `scripts/home-log new --due YYYY-MM-DD` writes the Due line; a date already come opens the issue as ready (HOME-508).
- `scripts/home-due [--apply]` brings TODOs back on their date and reports captures with no status or a bad date; session start shows the list, the orchestrator's queue step and the daily `home-sweep` workflow move them to ready (HOME-509, HOME-510).
- `scripts/labels` makes the label `todo`; run it once after the update.

### Changed
- The `task` skill no longer triggers on "remember to do X": a quick capture is the `todo` skill.

## [1.7.1] - 2026-12-06

### Fixed
- `term.sh send --relay` names a checkbox dialog (a question with several choices, rows like `1. [ ] Apple`): it says only the owner answers it, in that tab, and types nothing. Before, it said the dialog had no free-text row. It still never picks a listed option (home#159).

## [1.7.0] - 2026-12-06

### Added
- Units, optional and off until `home.config` holds `units.dir=units`: parts of a home's domain, one folder each, `<units.dir>/<slug>/UNIT.md` holding one sentence of what the unit is and what belongs to it. `scripts/unit new <slug> [--from <folder>]` makes one (copying a template folder of the home's own) and `scripts/unit list` prints each with its sentence. `scripts/home-log new --unit <slug>` labels the task `unit:<slug>` (the label is made when missing), `scripts/home-status --by-unit` groups the open issues by unit, and the `route` skill picks the unit of a request that stays in this home from the sentences. The base reads nothing else in a unit's folder: people, channels or checklists belong to a home's own template (HOME-503, HOME-504, HOME-505, HOME-506).

## [1.6.0] - 2026-12-02

### Added
- `scripts/base-update` merges this home's edits to base-owned files into each release instead of replacing them (three-way: the release you were on, the new one, your file). A clean merge is committed with the release and listed. On a conflict the commit holds the release's file, the working tree holds the merge with markers (`<<<<<<< release vB`, `||||||| base vA`, `>>>>>>> this home`), the files are listed and the exit is 4. An edit to code (a script, a hook or its template, a CI workflow, an executable file) is never kept on its own: the release's file stays, and the merge waits for the owner's review in `.local/base-update/review-<release>/`, not executable (listed under `HELD`), and the update commit runs no commit hook; the `base-update` skill resolves them and asks the owner only when the two changes contradict or the file is a guard or a hard rule. A copy of every edit is still saved in `.local/base-update/`. `scripts/checks/run` fails while a marker is left (HOME-499).
- Recommendations: `recommendations.md` lists 12 habits of work (the short final message, tab titles next to ids, the "Heads up" notice, no time estimates, the sticky account, re-checks of an owner action, review pages, the voice transcript check, Codex as an equal executor, caffeinate, the finished-tab subagents, a PR carried until green). Each is marked `[rec: <id>]` where it is written and applies only while on: `rec.<id>=on|off`, else `rec.default`, else on. The session-start report names the ones that are off (HOME-501).
- `configure` asks a new home which habits it wants and turns on only those: `rec.default=off` and `rec.<id>=on` per pick, answer key `rec.on` (HOME-502).
- Base maintainers: each change writes its own note in `release/notes/`; `release/assemble` makes the version and the changelog section at release time, so parallel changes no longer conflict on `VERSION` and `CHANGELOG.md` (HOME-500).

### Changed
- `CLAUDE.md` base block: rules 10, 13, 14, 18 and 19 keep their numbers; their habit parts are marked as recommendations, and rule 16 says an edit to a base-owned file is merged, not removed. A home with no `rec.*` key keeps every habit on, so nothing changes for it.
- The merge of your edits starts with the update after this one, because the update to this release runs your current command. To merge at once, run the release's own command: `git fetch base 'refs/tags/v1.6.0:refs/base-tags/v1.6.0' && bash <(git show refs/base-tags/v1.6.0:scripts/base-update) 1.6.0`.
- Test fixtures use neutral names.

## [1.5.0] - 2026-12-02

### Added
- Terminal helpers: a tmux pane is a tab. `term.sh open --tmux` starts a session in a detached tmux session named `<home folder>-<issue>` and records it like any tab; `screen`, `state`, `send`, `park`, `close`, `finished` and `survey` work on a pane by its tty, and its title is the tmux session name. A tmux pane starts with a clean login environment, and `resume`, `thaw` and `reopen` bring such a session back into tmux. Orchestrators that run workers while the owner is away can now close and park them through `term.sh`; a raw kill of such a worker made the bash guard ask the owner (HOME-496).
- `close` and `park` stop the session's own helpers after the session has exited: processes below it that match the new key `term.helpers_re` (default `playwright|mcp|modelcontextprotocol`; empty turns it off) and their children, such as a Playwright MCP server and its browser. Each by exact PID and only while its command line is unchanged; the session's own process is still never signalled (HOME-498, HOME-062).
- OpenSpec change `close-without-prompt`.

### Changed
- `close` and `park` refuse the session that runs the call: an orchestrator never closes or parks itself (HOME-497). `park`, like `close`, needs `--adopt` on a tab recorded as the owner's own. `--timeout` of `close`, `park` and `send`, and `park --issue`, take a plain number only.
- The orchestrate skill: close and park only through `term.sh`, never with a raw kill or `tmux kill-session`; start a worker that runs while the owner is away with `term.sh open --tmux`; write a brief with the file tool, not a shell heredoc (the bash guard reads heredoc text as commands).

### Fixed
- A Claude Code notice with options ("Enter to confirm · Esc to close", such as the autocompact announcement) now reads as a dialog: `state` prints `dialog`, and `close`, `park` and `send` treat it like a question. Before, it read as a draft, and `close` would have typed a probe key into it.

## [1.4.3] - 2026-11-30

### Fixed
- The guards no longer let everything through when `jq` is missing. `bash-guard`, `sensitive-guard` and the Codex dispatcher `codex-pre-tool` read the tool call with `jq`; without it they read nothing and exited 0. They now refuse (exit 2, "install jq") when `jq` is missing and when the input is not JSON; tests hide `jq` from the `PATH` (HOME-494).

## [1.4.2] - 2026-11-30

### Fixed
- `scripts/voice-collect` reads the voice format Codex writes today: `realtime_item` frames with the `voice_transcript` channel (it read only `transcript_segment` lines, which no real rollout holds, and returned "no transcript segment"). It reads zstd-compressed rollouts (`.jsonl.zst`, which Codex makes of older ones; before, it stopped with a UnicodeDecodeError), with Python's `compression.zstd` (3.14+) or the `zstd` command. It also reads the owner's typed turns, keeps the older segments, shows each turn's rollout ordinals (`#n`) and counts the owner's and the interviewer's lines per source (HOME-450).
- It fails loudly (exit 5, the transcript still written, the cases listed at its end) on a broken line, a line shape it does not know, or a text the voice layer handed the agent that is not in the owner's voice lines; exit 4 says why there is no owner text (HOME-492).

### Changed
- Orchestrate section 9: an agent checks every voice transcript against the raw rollout, in chunks, before any answer is matched; the collect step reads only a checked transcript (HOME-493). The transcript lines now read `**[hh:mm:ss] Me** #n: text`.
- Orchestrate section 9: every interview prompt tells the interviewer to ask one decision per turn, give each spoken item its own context, say which item and option each answer maps to (asking when unsure), and end with a check that every item got an answer (HOME-495).
- OpenSpec change `voice-frames`.

## [1.4.1] - 2026-11-27

### Fixed
- `term.sh survey --json` gave every tab an empty `title` on a real iTerm2: inside the tell block, AppleScript reads `tab` as iTerm2's tab class and wrote the word "tab" instead of a tab character. The separator is now set before the block. A new AppleScript check fails on a block that joins text with a bare `tab` (HOME-490).

## [1.4.0] - 2026-11-27

### Changed
- Terminal helpers: a "Heads up" notice above a session's input box (the line with "0: Dismiss") is no longer a blocker. `term.sh state` reports the state under it (the word `headsup` is gone), `send`, `park`, `close` and `freeze` type with it shown and never press 0, and `finished` judges the box under it (`unsure:notice` is gone). A text that starts with a digit gets one leading space while a notice shows, so the notice never takes that key (HOME-489).
- `term.sh regroup --dry-run` also plans a tab out of a window it shares with live sessions of another group or place, to a new window (HOME-491).
- `CLAUDE.md` base block: rule 10 says orchestrators never ask the owner to dismiss a notice; new rule 19: the tab's name goes next to each session id or tty named to the owner. The orchestrate and status skills say the same and how an orchestrator gets its name.

### Added
- `term.sh survey --json` gives each tab its `title`: the tab title the owner sees, without the status glyph and " (claude)". For display only, never a target (HOME-490).
- OpenSpec change `notice-and-tab-titles`.

## [1.3.0] - 2026-11-26

### Added
- Terminal helpers: every Claude Code session that `open`, `resume`, `thaw` or `reopen` starts gets a clear name with `--name`: `Orchestrator · <home>` for an orchestrator, `<home> #<issue>` for a worker, or the text of the new `open --name`. Claude Code shows it in the prompt box, the `/resume` picker and the tab title. Adopted tabs keep their own name. Resume lines in issues and freeze snapshots do not change (HOME-487).
- `term.role.<role>.window=<name>` in `.local/config`: every session of that role opens in one window of its own, for example all home orchestrators in an "Orchestrators" window. The tab's group (freeze record, thaw order, selectors) stays as before; `survey --json` shows the `place` (HOME-488).
- OpenSpec change `session-names`.

## [1.2.1] - 2026-11-25

### Fixed
- Wording only, no rule changed: the orchestrate skill and the route skill's description say what routing reads (`home-tree.md`, `home.config` and, when needed, the `## This home` section of a home below); `templates/home.config`, this changelog and the `route-skill` proposal say that with a tree, topics are only hints.
- The 1.2.0 notes leave out one change: without `home-tree.md`, the topics of a `role=parent` or `role=peer` home no longer route a request there. A child asked for its parent's or a peer's work names that home and opens no issue there; the owner may still pick the peer hand-off.

## [1.2.0] - 2026-11-25

### Added
- `route` skill: decides for each new request whether it stays in this home or goes to a home below it, from `home-tree.md`. One fit below: the issue goes there. Two fits: one question with the fitting homes. Routing goes down only; a request for a home above or beside gets no issue there (HOME-485).
- `templates/home-tree.md`: the tree of homes, each named by its repo, with Domain, Belongs and Not here (HOME-486). `home-tree.md` is the home's own file.
- OpenSpec change `route-skill`: the design and the evaluation (16 cases).

### Changed
- Orchestrate section 7 step 0 and task step 3 call the `route` skill. `homes.<name>.topics` decide only when a home has no `home-tree.md`; with a tree they are only hints.
- `CLAUDE.md` base block: every new request goes through `route` first; `home-tree.md` in "Where things live".

## [1.1.0] - 2026-11-24

### Added
- `CLAUDE.md` base block, rule 13: a session is resumed only under the account (profile) it was first launched under, never under another.
- OpenSpec change `sticky-session-account` (proposed, not built yet): HOME-484, the terminal helpers keep the first profile recorded for a session and report a session that runs under another one.

## [1.0.1] - 2026-11-22

### Fixed
- `scripts/base-update`: the home is always the folder above the script's `scripts/` folder. The base's own copy, or a test run from inside a home, no longer updates that home.
- A release may turn a base file into a folder, or a base folder into a file.
- Release tags are fetched with `--no-tags`, so they never land among a home's own tags (the sweep's plain fetch did that).

### Changed
- README and `base.manifest`: an update never deletes a home's own file at a base-only path; `scripts/checks/run` reports it, because a home keeps those names free.

## [1.0.0] - 2026-11-22

The first release. Homes made before it have no `VERSION` file; their first `scripts/base-update` finds the base commit they last merged and starts from there.

### Added
- Releases: tags `vX.Y.Z`, this changelog and a GitHub release for each. `main` moves only at a release.
- `VERSION`: the base release a home is on.
- `scripts/base-update`: one command for people and agents. Update to the newest release, to `base.pin`, or to a chosen version; `--dry-run` changes nothing; `--rollback` goes back one release with a new commit; `--check` prints the current, newest and target release. It refuses uncommitted changes and stops with exit 3 when the base cannot be reached.
- Base-owned paths always take the release's exact content. A home's edits to them are saved as a patch in `.local/base-update/` and listed, with where that text belongs; files a home added inside a base folder stay.
- README: "Your own rules and settings", the places a base update never touches.

### Changed
- The `base-update` skill runs `scripts/base-update` instead of its own git steps.
- The sweep reports `base-ahead` when a newer release (or the newest within `base.pin`) is out, and `drift` against the release the home is on.
- `CLAUDE.md` base block: rule 16 names the home section as the place for your own rules (a rule there may replace a base rule it names); "Where things live" lists your own places and `VERSION`.
