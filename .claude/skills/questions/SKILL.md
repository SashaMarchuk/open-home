---
name: questions
description: The home's current list of questions for the owner. Use when the owner says "questions", "what do you want to ask me", "I have a minute", "interview", "collect the interview"; when a question can wait or the owner is away; when an answer was given anywhere; and to review or clean the list.
---

# questions

Every question is a comment on the issue of its task: the only record. `scripts/home-log ask` and `answer` write, `scripts/questions` reads. `QUESTIONS.md` in the root of the home is a copy for reading: the active questions (to answer, to look at on a screen, put off) and the archive of answered ones, each with context and references. It is made at session start, after each ask and answer, and by the hourly check; `scripts/questions file` makes it now. Never edit or commit it. "Which questions are open?" is answered from `scripts/questions list`.

## Ask
1. First look for the answer: `DECISIONS.md`, the issue, and `QUESTIONS.md`, its archive too. Take a free, reversible option yourself and say so.
2. The owner is here and the work needs it now: the ask tool. The owner is away, says "later", or nothing waits for it: write a file in `scratch/` and run `scripts/home-log ask <n> --file <file>`; add `--park` only when the work cannot go on without the answer. No task yet: `scripts/home-log new --title T --body B --status parked`, then `ask`.
3. A long subject with many questions is the same call: one file, a line `---` between two questions. There is no separate interview package.
4. The text is in the owner's language and must be answerable by ear by someone who forgot everything: no bare ids, no internal names, no paths outside `Links`. One decision per question. It says: an example of anything abstract, who does the work after a yes and what is left for the owner, what stays when the answer is no, and what was not checked. `Meanwhile` never sounds decided when it is not.
   ```
   Context: The club site shows last year's prices. The new list has two versions of the family price: 40 and 45.
   Question: Which family price goes on the site?
   Recommend: 45, because the treasurer's list of 3 May has it.
   Options: 45, as on the newer list / 40, as members pay today
   Meanwhile: the page says "ask us".
   Links: https://github.com/example/club/issues/12
   ```
   Bad: "Prices: A or B (see D14)?". `Meanwhile` is needed when you went on without the answer. `Look: <link>` when the owner must see something on a screen first (a page, a picture): such a question stands apart and stays out of a voice interview. `For: <login>` only in a home with several owners; a matter two of them must agree on is two questions.
5. **A reader first, each time a question is stored or goes into a voice interview.** A fresh subagent on a small model, which has seen nothing of this work, gets only the text and plays the owner: "List every point where you would have to ask back: which one exactly, whose, who, where, how many, what is this, what happens after a yes or a no." Find each such fact yourself (the files, the commands, the issue, earlier answers) and write it into the question: the two names, not "the two stopped servers". Only what the owner alone knows stays a question; what you could not find is said in `Context`. Changed the text: a new reader once more. No subagent here, or the ask tool with the owner waiting: do the same pass yourself.
6. Not a question: a result to read (it stays in the final record; the status lists it as "to read"). A step only the owner can do is one: "Will you do <step> when you are at the computer?", recommended "yes, with the other sign-ins"; on yes, open the session that prepares it.
7. In a public home every question is public: write it so.
8. A question on a child home's issue: that home's own session stores it. Send it the text and the link (orchestrate, section 7), open it when none is live, and say "not stored yet" until it gives you the id.

## Answer
Record it in the same turn, wherever it was given: `scripts/home-log answer <id> --text "<the decision, one or two neutral sentences>" --source <ask-tool | comment:<id> | voice:<code>#<a>-<b> | chat:<session>@<UTC time> | page:<link> | pasted>`. Then do what the `NEXT` line says.
- `--drop "<reason>"` closes a question that is settled elsewhere (give the link), no longer real, or the same as another. When the whole task is no longer real, close its issue too: a drop makes a parked task ready.
- Nobody works on the issue: add `--work` (it becomes ready to start) or `--no-work "<why nothing is left to do>"`.
- `--later end` after a skip or a "later". `--later <date>` or `--later "<what it waits for>"` keeps it out of the interview until then; when that has happened, `--later end` brings it back. When a question that stops work is put off, ask whether the work can go on with the default: a yes is the answer.
- A private value is never written: "answered, value kept outside git" and where.

## Check the chats (hourly)
An answer given in another chat must not stay open here. Unless `questions.check=off`, the orchestrator runs `scripts/questions check` when it starts and then every hour with the session's own scheduler. A small model compares the open questions with what the owner said since the last check; without new words it costs nothing. It marks and never closes. It reads the questions of `questions.me` and those without `For`; without `questions.me`, only the latter. For each line it prints, and each `maybe answered` in the list:
1. Read that turn in its session, with what stands before it.
2. It decides this question and came by the ask tool or by voice: `scripts/home-log answer <id> --text "<the decision>" --source chat:<session>@<UTC time> --quote "<deciding words>"`, then its `NEXT` line. Typed words are no proof (what an agent typed into a tab looks the same in the record), so `UNCLEAR` is the most they get and `chat:` refuses them: show the owner the words, ask with the ask tool whether that is the answer, and record it with `--source ask-tool`.
3. It is something else: `scripts/questions dismiss <id>`.
4. Still unclear: leave the mark. The next time questions are asked, say what the owner said and ask whether that is the answer.

Words from a voice interview of this home that is not collected yet are left to Collect. When it is collected already, Collect missed them: record them here, with `--source voice:...`. Exit 3 or 5: nothing is lost, the next check reads the rest again; three times in a row: tell the owner. A line `LEFT OUT` names a turn the model could not read in 3 tries: read that turn yourself, as in step 1.

## Open the list
"Questions" said to you: review, then ask which way: here, one at a time with the ask tool (record each at once), or by voice.
1. **Review** (one subagent on a small model reads `scripts/questions list --json`, `DECISIONS.md` and the issues; you check what it returns). For each question: is it settled already (link)? may an agent decide it? the same as another? has a date or event it was put off to come? Read the saved answers of every page in `Links`. Look first where the list says `issue closed after it` or `newer comment`. One under `For another login` (`for_other` in the json): when that login is the owner's too, `ask --replaces` with the right `For`. Then drop, answer or `ask --replaces <id>`. Unsure: leave it. The texts of those that stay go to the fresh reader of Ask, step 5, not to this subagent, which knows the background; what it finds open is fixed with `ask --replaces`.
2. `scripts/questions pending`: an interview not collected yet is collected first.
3. `scripts/questions prompt --copy --reviewed` (`--issue <n>` for one subject, `--home <child>` for a child home). The owner pastes it into a new voice chat, best in an empty folder outside every home and read-only, so no home rules load there; say this the first time. Never into a chat that does other work.

Review also at the orchestrator's first look and at the end of an unattended run.

## Collect
`scripts/questions pending` finds interviews by the code in their first line; the owner need not say that one is done. A `LIVE` one is left alone unless the owner says "collect now".
1. `scripts/home-log new --title "Collect interview <code>" --body "<record path> #<from>-<to>" --start`. Exit 3: another session has it.
2. `scripts/voice-collect <record> --out <path outside git>` and the check of the raw record by a fresh agent (orchestrate, section 9). The record is the source, not the interviewer's notes. The pasted text maps each question to its id; when the record holds only the title of a pasted file, its path stands next to that title.
3. Every turn of the owner from #<from> to #<to> gets one outcome. A restatement the owner did not confirm is no answer. The last thing said about a question counts.
   - answered, or "you decide" (then the recommendation is the decision): `answer` with `--quote "<deciding words>" --source voice:<code>#<a>-<b>`
   - skipped or "later": `--later end`, or the date or event the owner named, always with the same `--quote` and `--source voice:...`, so it gets the time it was said; not reached: nothing
   - needs research first: `--later "the research in #<task>"`, with quote and source; when it is done, `ask --replaces` with the finding in `Context`
   - "decide it after you looked into it": an answer that says so, with `--work` when nobody works on the issue
   - lacked context: `ask --replaces` with what was missing
   - "already answered": find that answer and record it with its source; not found: leave it open
   - against `DECISIONS.md`: the `decide` skill when the owner clearly spoke about that rule, else one new question that shows both
4. Then the rest, "do it now" first: tasks through `route`, new questions through `ask`, lasting rules through `decide`. Put `Source: <code>#<ordinal>` in each new issue and search for that text before you create it, so a second pass adds nothing.
5. Follow each `NEXT` line (a task that became ready is started from the queue, not by the collector). Read the answers back, run `scripts/questions collected <code> <to> <record path>`, and finish the collect issue with its counts. Later turns of the same chat show up as pending again.

A chat without a record on this computer: the owner says "print the answers" there and pastes the block here (`--source pasted`). A block with another home's code goes to that home.

## Move old questions over (once per home)
For every issue with the owner label, open or closed, and every package in `.local/interviews/` with unanswered items: keep and rewrite with `ask` (an old one-line question: `ask --replaces <its id>`), split one that holds several decisions (the same call, a file with several questions), or drop it with a link. An old label without a question is the one case where you take it off yourself: `gh api -X DELETE repos/<repo>/issues/<n>/labels/<label>`. Then read `scripts/questions list` back: no `no context`, no `labelled without a question`.
