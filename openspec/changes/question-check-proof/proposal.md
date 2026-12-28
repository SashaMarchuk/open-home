## Why
A review of the hourly question check (HOME-607, HOME-608) found eight ways in which it could mark a question wrongly, cost more than it should, or stop for good. The gravest: a text an agent wrote counted as the owner's words, and one owner's words could answer another owner's question.

## What Changes
- HOME-607 changes: `questions.check=off` holds for every call; one check at a time; only the questions of the person of this computer; typed words are unclear at most; a long message is split and a finished part is not read again; what the model says is printed on one line of limited length.
- HOME-608 changes: `chat:` takes words of the ask tool and of voice only, from the folders of this home only, and only for the person asked.
- HOME-605 changes: `QUESTIONS.md` is written only when git ignores it.
- New HOME-614: `term.sh` keeps a time and a hash of each text it types, so the check can leave it out.

## Decided
- The record of a session does not tell a typed message from one that a script typed: both carry the same origin and source. So no typed message is proof, also when no script is known to have typed it.
- One hourly check makes at most 10 model calls; the next one goes on. The first check still looks back 14 days.
- The check runs under the account of the session that starts it; `questions.check_command` pins another one.
- `QUESTIONS.md` stays after a rollback; its first lines say when it was made.

## Impact
- `scripts/questions`, `scripts/lib/question-check`, `scripts/home-log`, `scripts/term/term.sh`, the `questions` skill, `templates/home.config`.
- Nothing to do by hand. The `checked:` line keeps its form. A home with several owners sets `questions.me` in `.local/config` to have questions with `For` checked.
