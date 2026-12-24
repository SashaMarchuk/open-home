# Decisions

Append-only. One entry per decision of the owner, newest last, written as the rule that now holds: no quoted words, no session ids, no local paths. An agent's default is not a decision: it goes to an owner issue instead. Supersede an entry by adding a new one and changing only the old entry's `Status:` line.

Entry format (ids continue one family: `D1`, `D2`, ...):

```
### <ID> — <title>
Decision: the final rule, in professional English
Source: the issue reference (owner/repo#93)
Status: active | superseded-by <newer ID>
Kind: owner | delegated
Decider: (Kind: delegated only) who decided, under which delegating entry or issue
Supersedes: (optional) the older ID this entry replaces
```

<!-- entries below -->
