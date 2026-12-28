# The one parser of owner questions and their answers. Used with: jq -L scripts/lib 'include "questions"; ...'
# Input everywhere: the array of an issue's comments, as the REST API gives them
# (id, body, created_at, updated_at, author_association, user.login).
#
#   <!-- home-log question run=<run id> parked=<yes|no> -->      then "Name: text" fields
#   <!-- home-log answer=<question comment id> kind=<answered|dropped|later> said=<UTC time> source=<source>
#        [work=<yes|no>] [until=<YYYY-MM-DD>] [waits=yes] [by=<comment id>] -->     then the text
# An older one-line question is the line "- Open question for the owner: ..." in a run's own comment.
# Neither marker matches "<!-- home-log run=", so claims and final records never read them.

def owner_side: .author_association as $a | ["OWNER", "MEMBER", "COLLABORATOR"] | index([$a]) != null;
def clean: gsub("\r"; "") | gsub("^\\s+|\\s+$"; "");
def attrs: split("\n")[0] | [scan("([a-z]+)=([^ ]+)") | {key: .[0], value: .[1]}] | from_entries;
def rest: gsub("\r"; "") | split("\n")[1:] | join("\n") | clean;
def field_names: "Context|Question|Recommend|Options|Meanwhile|Look|Links|For";
# fields: "Name: text" blocks -> an object with lower-case names
def fields:
  reduce (gsub("\r"; "") | split("\n"))[] as $l ({o: {}, k: null};
    ($l | capture("^(?<k>" + field_names + "):[ \t]*(?<v>.*)$") // null) as $m |
    if $m then .k = ($m.k | ascii_downcase) | .o[.k] = $m.v
    elif .k then .o[.k] += "\n" + $l else . end)
  | .o | map_values(clean) | with_entries(select(.value != ""));

# the lines above the first empty one: a line of the report below it is never a field
def header: gsub("\r"; "") | split("\n\n")[0];
def runs: [.[] | select(owner_side) | select(.body | test("^<!-- home-log run=[^ ]+ state=[a-z]+ -->")) |
  (.body | attrs) as $a | {id, run: $a.run, state: $a.state, at: (.updated_at // .created_at),
    waits: (.body | header | capture("(^|\n)- waits for: (?<w>[0-9,]+)").w // "" | split(",")),
    resume: (.body | header | capture("(^|\n)- resume: (?<r>[^\n]*)").r // "-"),
    old: (.body | header | capture("(^|\n)- Open question for the owner: (?<q>[^\n]+)").q // null)}];
def answers: [.[] | select(owner_side) | select(.body | test("^<!-- home-log answer=[0-9]+ ")) |
  (.body | attrs) as $a | {id, q: ($a.answer | tonumber), kind: $a.kind, said: ([$a.said // .created_at, .created_at] | min), source: ($a.source // "-"),
    work: ($a.work // null), until: ($a.until // null), waits: ($a.waits == "yes"), by: ($a.by // null),
    at: .created_at, text: (.body | rest)}];
# a comment a person wrote: no home-log marker
def people: [.[] | select(.body | test("^\\s*<!-- home-log") | not) | {id, at: .created_at, login: (.user.login // "-"), ours: owner_side, body}];

# questions($issue; $labels; $needs; $today): every question on the issue with its computed state.
#   $issue = {number, title, state, closed_at}, $labels = [names], $needs = the owner label
def questions($issue; $labels; $needs; $today):
  . as $c | runs as $runs | ([$runs[] | select(.state != "delegated")] | sort_by([.at // "", .id]) | last) as $newest | answers as $ans | people as $people |
  ([.[] | select(owner_side) | select(.body | test("^<!-- home-log question ")) | (.body | attrs) as $a |
      {id, run: ($a.run // "-"), parked: ($a.parked == "yes"), old: false, asked: .created_at, text: (.body | rest)} | .f = (.text | fields)]
   # an old one-line question counts while the issue carries the owner label: taking the label off answered it
   + [$runs[] | select(.old) | . as $r | {id, run, parked: (.state == "parked"), old: true,
        asked: ([$c[] | select(.id == $r.id)][0].created_at), text: ("Question: " + $r.old), f: {question: $r.old},
        unlabelled: ($labels | index([$needs]) == null)}])
  # a run parked after it had asked waits for what it asked: its own comment names those questions
  | map(. as $q | .marked = .parked | .parked = (.parked or any($runs[]; .run == $q.run and (.waits | index([$q.id | tostring]) != null)))
      | ([$ans[] | select(.q == $q.id)] | sort_by([.said, .id])) as $a | ($a | last) as $last |
      . + {issue: $issue.number, title: $issue.title, tail: "\($issue.number)-\((.id | tostring)[-4:])", full: "\($issue.number)-\(.id)",
           last: $last, heard: ([$a[] | select(.kind == "later")] | length > 0)}
      | .open = (((.unlabelled // false) | not) and ($last == null or $last.kind == "later"))
      | .held = (.open and $last != null and (($last.until != null and $last.until > $today) or $last.waits))
      # it stops the work while the run that asked is the newest one here, is parked, and did not write since the answer
      | .stops = (.parked and $issue.state == "open" and $newest.run == $q.run and $newest.state == "parked"
                  and (.open or $last == null or $last.at >= ($newest.at // "")))
      | .no_context = (.f.context == null)
      | .waiting = ($last != null and $last.kind == "answered" and $last.work != "no"
                    and ([$runs[] | select(.at > $last.at)] | length == 0))
      | .newer = ([$people[] | select(.at > $q.asked)] | last)
      # only an owner's comment, or one by the person asked, is worth reading out in an interview
      | .note = ([$people[] | select(.at > $q.asked and (.ours or (.login | ascii_downcase) == ($q.f.for // "" | ascii_downcase)))] | last)
      | .closed_after = ($issue.state == "closed" and ($issue.closed_at // "") > $q.asked))
  # the short id, or the full one while two questions of the issue end in the same digits
  | . as $all | map(.tail as $t | .short = (if ([$all[] | select(.tail == $t)] | length) > 1 then .full else $t end))
  | sort_by(.id);

# run_question($run): open (the run stopped at it) | answered (since the run last wrote) | none
def run_question($run):
  . as $c | runs as $r | questions({number: 0, state: "open"}; ["x"]; "x"; "0000") | map(select(.run == $run)) |
  if any(.[]; .open and .parked) or any(.[]; .open and .old) then "open"
  elif any(.[]; .last != null and .last.kind == "answered" and ((.last.at // "") >= ([$r[] | select(.run == $run)] | last | .at // ""))) then "answered"
  else "none" end;
