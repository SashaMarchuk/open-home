---
name: repo-hygiene
description: Keep repos to final requirements in professional English. Validate mode checks a change before a commit (code repo, DECISIONS.md, CLAUDE.md, wiki) for quoted words of people, interview or call text, session ids, journals of how work was done, raw data and personal data. Cleanup mode cleans a repo that already holds them. Use before committing docs, requirements, decisions or wiki pages; when writing a DECISIONS.md entry; or when asked to check or clean a repo of quotes, transcripts or history.
---

# repo-hygiene

A repo holds the final requirement, not what someone said or how the work got there.

## What belongs

1. **Code repo.** Requirements, specs, product facts, architecture decisions (the outcome), how-tos and code. Write each one as the current final state, as if it had always been so. No change history ("was X, now Y").
2. **Owner intent line.** A requirement may carry one line `Owner intent: <professional English rendering>`. It holds no verbatim words, no name, no date, no link and no session reference.
3. **Language.** English. Product text shown to users in another language (UI strings, prompts, test fixtures for them) is product content and stays.
4. **Agent tooling.** Material of an agent harness or run (run logs, tickets, supervisor notes, hand-offs, prompts) lives only in the one folder the repo gives it (for example `.harness/`), never spread through the repo.
5. **Home.** A `DECISIONS.md` entry follows the Entry format block at the top of the file. By default that is `Decision:` in professional English and `Source:` with the issue reference (for example `owner/repo#93`): no `Quote:`, no `Gloss:`, no session id, no local path. A home whose Entry format block keeps `Quote:` lines has chosen to keep quotes; there they stay in `DECISIONS.md` and nowhere else. The home section of `CLAUDE.md` and the wiki state the rule or the fact in English and cite a decision id or an issue. Neither file says that it was rewritten.

## What never goes in

- Verbatim words of the owner or anyone else, in any language: «…» speech, `Quote:`/`Gloss:` lines (outside a `DECISIONS.md` that keeps quotes), "word for word", "his words", interview turns.
- Attribution and dating of decisions: "<name> said", "owner decision Q7", "(<name> 05.11)", "decided on the 23.11 call".
- Session ids or UUIDs with line numbers, transcript timestamps, private memory keys.
- Call transcripts, chat, Slack or DM copies, interview logs and journals of the work.
- Local paths to private material (home folders, voice transcripts, private work folders).
- Personal data beyond what the product needs (chat user ids, HR details, private emails), and secrets.

## Validate mode (before a commit)

1. Run `scan.sh <repo> [<path>...]` from this folder. With no paths it scans the staged diff (`git diff --cached`). It prints the lines that match the signals above. Names of people and private path fragments it should also flag come from `hygiene.names` and `hygiene.private_paths` in the home's config, or from `HYGIENE_NAMES` and `HYGIENE_PRIVATE_PATHS` (each a `|`-separated list).
2. Judge each hit. Product text and code that only handles another script are fine. Everything else is rewritten to the rules above before the commit.
3. A new `DECISIONS.md` entry is written in the file's Entry format (rule 5) from the start.

## Cleanup mode (a whole repo)

1. Work on a branch from the default branch, in a worktree that does not disturb another session's checkout. Never rewrite git history.
2. Inventory: run `scan.sh <repo> --all`, then list each file with hits.
3. Classify each file:
   - **keep**: product text, clean files, a `DECISIONS.md` that keeps quotes (rule 5);
   - **rewrite**: real requirements or decisions that carry quotes or attribution. Rewrite to rules 1-2, meaning unchanged;
   - **move**: agent tooling outside its folder (rule 4);
   - **delete**: pure history (transcripts, journals, interview logs, sweeps). Only when nothing reads it (grep code, tests, CI, scripts and links) and every final requirement in it exists elsewhere. Otherwise move the requirement first, or rewrite instead.
   - **leave**: anything disputed, and paths the repo protects (for example a guarded `openspec/changes/archive/`). The simplest choice wins.
4. Fix every reference to a moved or deleted file.
5. Validate: a second agent, with no part in the cleanup, reviews the diff against these rules and checks that no meaning was lost and nothing broke (the repo's own checks pass). Fix and validate again, at most three rounds.
6. One pull request per repo, through the repo's own rules, carried until its checks are green and every review comment is answered.
