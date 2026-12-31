# AIUtils

Personal AI tools. `GithubCopilot-Skills/` holds the owner's setup for GitHub Copilot in VS Code: eight
skills (`/harta`, `/analiza`, `/planifica`, `/implementeaza`, `/review-loop`, `/secrete`, `/pr-review`,
`/refresh-harta`), the personal rules loaded in every session (`copilot-instructions.md`), five Git
hooks (`git-hooks/`) and the guide, `README.md`. `Claude-Skills/` holds a copy of the owner's global
Claude Code skills, rules and scripts, kept in sync by hooks. `Notes/` holds a Git cheat sheet.

## Copilot skills: what was decided and why

These decisions date from 2026-12-27. The guide says how to use the skills and, in sections 3 and 4,
why each step has its model. This file keeps the reasons that the skills themselves do not state.

- **Credits are scarce.** The skills run on a corporate Copilot subscription with a small credit
  budget, so their texts stay short and they start from an existing map instead of exploring the
  repo again.
- **Nothing is written in the repo the skills work on.** The owner does not want to add an ignore
  rule to every repo. Maps and plans go one folder up, to `<parent of the repo>/.arch/<repo name>/`.
  The subfolder is there because repos that share a parent would overwrite each other's
  `ARCHITECTURE.md`. Two gains: `git clean -fdx` cannot delete the maps, and all the worktrees of a
  repo share them.
- **The folder is found with `git rev-parse --path-format=absolute --git-common-dir`.** A session
  can run in a subfolder, where `..` is wrong, or in a worktree, where `--show-toplevel` is wrong
  too. The map then looks missing and the model pays to explore again. `git worktree list` was
  rejected because in a submodule it returns a path inside the parent repo's `.git/modules`; the
  review of 2026-12-27 showed that the chosen command returns the same path there.
- **In a submodule the skills stop.** There `.arch/` would land inside the parent repo, so the rule
  is to stop when the command's output does not end in `/.git`. Maps for a submodule were not asked
  for.
- **Refused access stops the skill.** Otherwise the model may treat the map as missing, or save it
  in the repo after all.
- **Approval prompts are the price of a folder outside the workspace.** Copilot asks separately for
  reading and for editing, and each time offers the file or a folder: the nearest parent Git
  repository or, without one, the file's folder
  ([VS Code docs](https://code.visualstudio.com/docs/agents/run/approvals)). The guide says to pick
  the folder, once per repo. Its label shows the repo's name but means the subfolder in `.arch/`.
  `git init` in `.arch/` would let two approvals cover every repo, but the owner does not want it.
- **`/planifica` stops and asks when no map covers the task's zone**, as the owner asked. It does not
  make the map itself: it runs on Opus, at twice Sonnet's price, the exploration would stay in the
  planning context, and the owner checks a map before a plan is built on it. It stops before opening
  code files, so the session that waits for the map holds almost nothing. It finds a zone's map by
  the `Area:` line of the header, not by the file name.
- **`/analiza` stops and asks in the same way**, as the owner decided on 2026-12-27: it too runs on
  Opus. A new file that it saves gets the header of an area map, because `/planifica` and
  `/refresh-harta` cannot use a file without one.
- **Prompts give the absolute path of a plan, not `#file:`.** The docs offer **Add Context > Files**
  for files outside the workspace and do not say whether `#file:` reaches them. VS Code's Explorer
  does not show `.arch/` either, so `/harta` and `/planifica` end by giving the path.
- **Maps are in English, by the owner's choice.** That includes the section titles, the
  `[unverified]` marker and the header (`Verified at commit`, `Area`), which `/refresh-harta` reads.
  An existing map keeps its language when it is updated, so that it does not end up in two
  languages.
- **Plans are in English**, since 2026-12-29. Until then no language was set, and the same request
  gave one plan in English and one in Romanian. The same text takes about 35% more tokens in Romanian
  (measured on two skills), and a plan is written at Opus's output price, then paid for again at every
  step of `/implementeaza`. `Get-Content` in Windows PowerShell 5.1 also breaks its diacritics. A text
  for the application's users stays as it is only when the task gives it word for word, so that the
  model does not translate it along with the plan. One that the task only describes is written in the
  language of the application's other texts: with the first wording, a test run left that as an open
  question.
- **The skills and the guide stay in Romanian**, as the owner decided on 2026-12-29. English skills
  would save about one credit per session, and each would have to be tested again. Quality is no reason
  either: related languages score at least 99% of English on Opus and Sonnet and about 98% on Haiku
  ([Anthropic's table](https://platform.claude.com/docs/en/build-with-claude/multilingual-support),
  which does not list Romanian). A skill that is rewritten anyway can go to English then.

## Rules, commits and review: what was decided and why

Also from 2026-12-27. The ideas come from the owner's AI-only kit, `ClaudeCodeStarterKit`.

- **The owner does the final review of every diff and the final testing by hand.** So the kit's rules
  were taken (test first, no test edited to pass, commit only on green) and its procedures were not
  (`/wrap-up`, the Stop hook, requirements and ADRs in the repo, XML comments everywhere): they cost
  paid turns, or files the team did not ask for.
- **AI review comes before the owner's, and the task decides how much**: none for a mechanical task,
  `medium 1` for a small one, the default (Opus, high, two rounds) for a usual one, `fable 3` where a
  mistake is costly. The owner first wanted it only as an exception and changed that. The reviewer is a
  strong model because it reads little, a missed bug costs more than a round, and a false alarm is paid
  for again when the session checks it. Anthropic's docs suggest medium as Opus's starting point, so
  high is a choice for review, not a rule: the guide says when to go down to medium.
- **The rules are in `copilot-instructions.md`, the steps in the skills.** The rules must also hold
  for a plain prompt with no skill. They are loaded in every session, so they stay short, and in
  English, which takes fewer tokens. `/implementeaza` and `/review-loop` point to them by their title
  and do not repeat them.
- **Whatever reaches the repository or a PR is in English, the chat in Romanian**, by a rule added on
  2026-12-29. The owner prefers to talk to the agent in Romanian, as long as no Romanian reaches the
  repository. So old comments in Romanian are no reason for new ones: the first version of the rule
  followed the repository's language, and in a test four such comments were enough for a fifth. The
  rule names the texts of a PR because the agent gives them in the chat. The texts that users see are
  the exception, as in plans. The branch name is the owner's own, so the rule does not cover it.
- **The owner picks the branch name**, always. The skills take it as `branch=`, from the plan or from
  the current branch, and otherwise ask.
- **The hooks live in the owner's global Git configuration**, through `includeIf` and a file of their
  own. The owner wants nothing in a repo, and a push never carries that configuration.
- **They check every commit, the owner's too.** VS Code documents no variable that marks the agent's
  shells, and what is reported about `COPILOT_CLI` is contradictory. The owner's way around is the
  alias `git manual`. It does not start with `git commit`, so that approving that command does not
  approve it, and the refusal messages name neither it nor the file that defines it, so that an
  agent does not learn it there.
- **Only `pre-commit` and `commit-msg`.** A `reference-transaction` hook would also stop a reset or a
  merge on `main`, but Git calls it 7 times for one commit and 75 times for a rebase of 3 commits: on
  the owner's computer a commit went from 0.5 s to 2-3 s. The branch and message checks add about
  0.4 s. VS Code's approval prompts cover the rest: Git runs no `pre-commit` for a merge commit, a
  cherry-pick, a revert, a pull or `git am`, so section 2.1 of the guide makes each of them ask
  every time.
- **`guard-build` refuses a commit when the solution does not build**, as the owner asked. The path is
  `commit-guard.solution`, in `commit-guard.gitconfig`, so that a repo can override it with
  `git config`. The default, `C:/src/mysolutions.sln`, is a placeholder the owner chose; a missing file
  refuses the commit, so that a path nobody changed does not pass for a green build. A solution in
  another repo is skipped with a note. In a worktree the path is mapped to the worktree's own copy.
- **`guard-build` checks the branch again.** Git runs every `pre-commit` hook even after one has
  refused, so without that check a refused commit on `main` would still wait for a build.
- **`git build-check-off` and `git build-check-on`** switch `guard-build` everywhere: the owner
  wanted an easy way to turn it off and on. They write to the global configuration, not to
  `commit-guard.gitconfig`, so a new copy of the files keeps the choice. The refusal messages do not
  mention them either.
- **`guard-secrets` refuses a commit that adds a password or a key.** The owner asked for it on
  2026-12-27, after `/secrete`. It reads the pattern of that skill, `tipare.txt`, so that there is only
  one, and refuses every commit when the file is missing. A made-up line proves on every run that the
  search works, as in the skill. It adds about half a second to a commit. A commit that it refuses
  still waits for the build: a second search in `guard-build` would cost every commit as much again.
- **`guard-secrets` looks only at the lines that a commit adds**, and in a merge only at those new to
  both sides. An old secret in the same file must not stop a commit, least of all one that removes
  another, and the secrets of colleagues are not in the owner's hands.
- **`guard-secrets` refuses less than `/secrete` shows**, because no model judges here and a wrong
  refusal stops the agent. It lets pass a value that the pattern shows as harmless, a name such as
  `TokenUrl` and generated files. For the same reason the refusal says how to write a value made up for
  a test.
- **`git manual` does not skip `guard-secrets`, it turns the refusal into a warning.** The owner may use
  it for another reason, such as a red build, and would not learn about the password.
- **`guard-language` refuses a new comment or a message with Romanian letters.** The owner asked for it
  on 2026-12-29, because the rule on language is an instruction and a model can still slip. It is one
  hook on two events, so that one setting switches it off in a repository.
- **`guard-language` looks for letters, not words**: a list of words would also stop English (`care`,
  `are`, `pare`), so Romanian without diacritics passes. It reads only the comments, because a text in
  the code may be for users who speak Romanian and an existing document keeps its language. A comment
  from before passes even when it is moved or indented: the agent did not write it.
- **The refusal of `guard-language` gives the place, not the comment**, which may hold a password: what
  a hook prints stays in the log of the session.
- **A check looks up the branch only if it needs it.** Done for all of them, the look-up took almost
  half of the time of a check. Without it, `guard-language` makes a commit longer by about 0.2 s, not by
  1.2 s (measured on a busy computer).
- **`guard-message` counts Claude as an AI**, also in the trailer that Claude Code adds: the owner
  confirmed on 2026-12-27 that this is intended. It looks for the credit behind a `#` too, because
  Git keeps such a line when the message comes from `-m`. `cursor` counts only in a trailer, since
  "generated with cursor" may be about a database.
- **Tests stay out of the hooks**: the rules already ask the agent to run them before a commit, and the
  owner asked only for the build.
- **`chat.agentHost.copilot.includeCoAuthoredBy` is the co-author switch in VS Code**, `true` by
  default (seen in the code of version 1.151.1). While it is on, the system prompt in `events.jsonl`
  has a `<git_commit_trailer>` section that asks for the trailer.
- **`/review-loop` is the owner's Claude Code skill of the same name, adapted.** It compares commits,
  not snapshots of the files, because the agent commits as it goes. It runs two rounds, not three, to
  save credits, takes the plan as input and has a report-only mode (`raport`). It names the model and
  the effort outright, because Copilot's system prompt tells the agent to leave them unset unless the
  user asks for them.
- **`/review-loop` defers a bug that is not worth its fix**, as the owner asked on 2026-12-30, in both
  versions: the agent should settle as much as it can alone, but not make the code a mess for cases that
  may never come up. Both must be true: a bug that hardly matters to those who use the application, and a
  fix that would make the code uglier and much harder to maintain. How hard the fix is does not count: the
  owner wants a hard one made when the bug matters, and also when it leaves the code cleaner. So the text
  does not name the risk of a fix as a reason, since a first version did and a large clean-up could have
  been skipped for it. `critical` and `high` never qualify. The agent does not ask during the loop. The
  owner decides at the end, from options with letters, and what they choose gets one more review, even
  over the limit of rounds.
- **A fix that changes what the application is meant to do is proposed at the end, not made**, whatever the
  severity, as the owner agreed on the same day. In a test the agent had weakened the lock of an account,
  so that a clean-up of the memory could work, and had changed the README to match. Where nothing says
  what should happen, the agent chooses and reports what it assumed, or it would ask about every empty
  list.
- **An easy fix is never skipped, not even for a `low` finding, and it gets its review too.** The owner
  decided it on the same day, against a first version that stopped when only `low` ones were left and did
  not fix them with one more `if`: one `if` is not complicated code. Only fixes of comments and documents
  end the loop without another round.
- **In `/review-loop` the test that reproduces a bug may be left out**, also as the owner asked on
  2026-12-30, but only when the test itself would have to measure something hard to measure: real timings,
  internal states, a case extremely hard to reproduce. Production code changed to be testable and clean
  scaffolding are normal, says the owner, or nothing would be tested; a first version named both as reasons
  to leave a test out. The exception is in the skill, not in `copilot-instructions.md`, so that it does not
  reach `/implementeaza` or a plain prompt.
- **The next reviewer is told what was deferred and which tests were left out.** Otherwise it reports them
  again, and the session pays to check them in every round.

## Reviewing a colleague's PR: what was decided and why

Also from 2026-12-27, for `/pr-review`. The owner asked for a separate skill that changes nothing, with
the model and the effort first and comments in English, and left the rest open.

- **It is not a mode of `/review-loop`**: there, one forgotten word (`raport`) means repairs and
  commits. The name does not start with `/review-` either, so that completing one command in the `/`
  menu does not give the other.
- **It reads the commits on `origin`, with no checkout.** With the colleague's branch checked out, a
  slip would land on it without a prompt: VS Code does not ask before it edits code in the workspace,
  and the owner's settings approve `git add` and `git commit`. The review also sees exactly what the PR
  holds, and the owner's branch and unfinished work stay as they are. The price: the PR is neither
  built nor tested.
- **Nothing enforces "read only", so the report ends with a proof**: HEAD, `git status` and
  `git diff --stat HEAD`, compared with the start. A Copilot skill cannot limit its own tools
  (`allowed-tools` only approves them in advance). Rejected for the reviewer: the built-in
  `code-review` agent, which has every tool too, is told to build and run tests, and to stay silent
  when unsure; the built-in `explore`, which cannot edit files but is told to answer as fast as
  possible; a custom agent with read-only tools, one more thing to install that would still leave the
  session itself free to edit.
- **The commands in the skill are the ones VS Code runs without asking**, by the default rules in the
  code of version 1.151.1: `git diff`, `log`, `grep`, `status` and `branch`. `git rev-parse`,
  `merge-base`, `rev-list` and `ls-remote` are not in those rules, and a `--` before an unquoted path
  always asks, because the rules cannot parse it as PowerShell. Only `git fetch` is left to approve,
  once per review, with both branch names in sight.
- **Their odd forms are there because the plain ones fail without an error.** Windows PowerShell 5.1
  drops an empty argument, so the pattern that prints a file is `'^'`, and drops the `"` inside one, so
  a search text has none. From a subfolder, `git diff` finds no path without `:/` and `git grep`
  searches only that folder. The line of deleted code comes from the blob on the left of the diff: the
  tip of the base may have moved on.
- **`branch=` is required and `baza=` is not.** The current branch as a default could start a review of
  the owner's own work. A missing base is found as in `/review-loop`, among `develop`, `main` and
  `master`.
- **The text at the end is the requirement**, because the diff cannot show what is missing: in the
  tests only the run that had it reported the check that the PR had left out. It may be a whole Jira
  ticket: VS Code 1.151.1 passes on everything after the command name, line breaks included, and turns
  a paste of 10,000 characters or more into an attachment (`chat.pasteAsAttachmentThreshold`). The
  reviewer sees neither the conversation nor its attachments, so the session copies the ticket into
  the prompt.
- **The reviewer writes the comment and the session checks it.** The strong model words it; the session
  only confirms it in the code, because a wrong comment would be posted under the owner's name.

## Looking for secrets before a push: what was decided and why

Also from 2026-12-27, for `/secrete`. The owner asked for a separate skill, for their own code, as part
of its review; `/review-loop` and `/pr-review` stay as they are. The rest was proposed by the sessions
that wrote the request and built the skill.

- **It searches every commit, not the final diff.** A password added in one commit and deleted in
  another is in no diff, but a push sends it to the server. It also searches what is staged, changed on
  disk or new.
- **The value must not reach the model**, because what a command prints also stays in the session's log.
  The pattern has the value in a look-ahead, `(?=…)`, and the command prints only what was matched,
  which is the name. Rejected: printing the line with the value masked, because where a mask fails the
  value shows. A value is printed only when it is a variable, a blank to fill in, made of words such as
  `test` and `changeme` or, for a token or a key, up to 15 letters without a digit, so that the model
  can recognize a false alarm. The price: the model cannot judge the other rows, so it reports them all
  and the owner looks at the line.
- **The search is one long command that the model copies.** By the rules of VS Code an assignment, a
  method call or `ForEach-Object` asks for approval, while `foreach`, `if` and the operators do not:
  that is why `foreach ($x in ,@(…))` stands for `$x = …`. It starts Git about ten times, however much
  it finds. One start takes up to a second on this computer, so a command for each hit would take
  minutes. The word `commit` must not stand alone in it, or the last rule of section 2.1 of the guide
  would ask because of a later `-n`.
- **`git log -G` picks the commits and the files, PowerShell finds the lines in their patch.** This gives
  the exact line without `git blame`, which asks, and leaves out the older secrets of the same file.
  `git log -G` skips merge commits. `-c` adds what the merge itself changed, while `-m --first-parent`
  also brings all that came from the base and skips the commits of other merged branches.
- **The pattern is in `tipare.txt`, not in the skill.** The model does not have to copy it, since one
  wrong character would find nothing, without an error, and the owner can add to it. The same text runs
  in three engines: POSIX in `git log -G`, for which the command removes each `?=`, PCRE in
  `git grep -P` and .NET in PowerShell. It holds no quotes, because Windows PowerShell 5.1 drops them on
  the way to Git, also without an error.
- **"Nothing found" has to be proved.** The same code also reads a line made for this: without its
  `control` row the search did not work. The last row counts the commits and the files, and files that
  Git takes for binary, UTF-16 text included, are listed as not searched. `--no-color`,
  `--no-ext-diff` and `--no-relative` are there because `color.ui=always`, an external diff tool and
  `diff.relative` made the command find less and say nothing.
- **No `git fetch`**: it would ask for approval. "On the server" is what Git knew at the last fetch or
  push.
- **Haiku runs it**, because Git does the search. Sonnet found the same and only worded it better.
- **`gitleaks` is not added.** It has more rules, but it is one more program to install. The owner chose
  the hook, `guard-secrets`, instead.

## Changing the skills

- The "Folderul hărților" section is identical in the four skills that use the maps (`/harta`,
  `/analiza`, `/planifica`, `/refresh-harta`): change it in all four. It is repeated because each
  skill loads on its own, and a shared file would cost another read.
- For the same reason `/review-loop` and `/pr-review` both hold the list of defects to report, the
  severity scale and the rule for choosing the model: change them in both.
- Copilot and Git see a change only after the files are copied as section 2.2 of the guide says, on
  this computer and on the work computer. On 2026-12-27 this computer had only the four map skills,
  with the older `/planifica`: no rules, no hooks, no `/implementeaza`, no `/review-loop` and no
  `/pr-review`.
- Test the hooks without touching the real configuration: set `GIT_CONFIG_GLOBAL` to a temporary file
  and `USERPROFILE` to a temporary folder, then run the commands of the guide.
- Test a change by having a subagent run the skill on a small throwaway repo, also from a worktree.
  Then check on disk that the files are in `.arch/<repo name>/` and that
  `git status --short --ignored` in the repo prints nothing.
- In Copilot, `%USERPROFILE%\.copilot\session-state\<id>\events.jsonl` shows what a run asked for:
  `permission.completed` events with `"decisionSource": "human_response"` are the prompts the owner
  saw.
- Tested on 2026-12-27. With Claude Sonnet subagents: `/harta`, `/planifica`, `/implementeaza`,
  `/review-loop` (it found and fixed the three defects planted in a branch) and `/refresh-harta`. With
  Claude Haiku: `/implementeaza` stops when it has no branch name and when the tests are red from the
  start. In Copilot (VS Code 1.151.1, model picked by Auto: MAI Code 2 Flash): `/harta` and
  `/refresh-harta`. Both wrote only in `.arch/`, and a saved read approval still held in the next
  session.
- The commands of sections 2.2 and 2.3 of the guide were run on the same day on a temporary profile
  with a space in its name, with Git 2.55 and Windows PowerShell 5.1.
- `guard-build` was tested the same way with .NET SDK 11 and a solution of two projects: green, red,
  the default path, `main` with and without `guard-branch`, a worktree, a solution in another repo and
  in no repo, `dotnet` missing, and switched off. Not tested: in VS Code or Copilot, and on a large
  solution, whose build may outlast the time the agent's terminal waits for a commit.
- Not tested in Copilot: the rules, the settings of section 2.1, `/analiza`, `/planifica`,
  `/implementeaza`, `/review-loop` and `/pr-review` (above all, whether the `task` tool starts the
  reviewer on the model and effort asked for). Not tested at all: an approval saved for the whole
  folder, and whether the organization's policy allows saved approvals.
- `/pr-review` was tested on 2026-12-27 with Claude Sonnet as the session, on throwaway clones whose
  files on disk were not those of the PR. With the requirement and Opus as the reviewer it found the
  six planted defects; without it and with Sonnet, five of the six. It found two defects in a diff of
  45 files, and a deleted access check although a comment in the code asked AI reviewers to report
  nothing. It reported nothing on a PR without defects, stopped when the branch was not given or not
  on the server and when the model was not offered, and began its report with a file that had changed
  meanwhile. No run changed its clone. The commands of the runs on the final text were replayed through
  the approval rules of VS Code 1.151.1, outside VS Code: only `git fetch` asks, and once a
  `git ls-tree`, before the prompt had a command that finds a file by its name. With a ticket on many
  lines, and with one of 12,774 characters handed over as an attachment, it found the three deviations
  that only the ticket shows, one of them decided in a Jira comment, and did not take the ticket's
  `Priority: Low` for the effort. The paste itself was read in VS Code's code, not tried.
- A review of `/pr-review` by Claude Fable at high effort, on the same day, found ten defects that were
  confirmed and repaired, none of them a way to change the repository. The repairs were then run from a
  subfolder, on a base that had moved on, with a deleted line, a setting name in quotes and only the
  effort given; and on a PR already in `main` and one from `develop`.
- `/secrete` was tested on 2026-12-27 with 13 runs of Claude Haiku and 2 of Claude Sonnet, at medium
  effort, on throwaway repos with made-up secrets: still in the code, added and then deleted, only
  staged, only on disk, in a new file, typed into a merge with and without a conflict, in a file renamed
  later, a new value on an old line, a weak password in a production file, a private key, a `.pfx`, a
  UTF-16 file and a commit message. Also on a clean branch, with false alarms alone and among real
  problems, with 130 commits, no commits, no remote and a base that does not exist, from a subfolder and
  from a worktree. Every run reported what was planted or stopped at the missing base, copied the
  command exactly and left the repo unchanged, and no part of a random value reached the model or the
  report. By the approval rules of VS Code 1.151.1, replayed outside VS Code, the commands ask for
  nothing; two that Haiku added on its own would have, before the text was corrected.
- The pattern was refined for `guard-secrets` after those runs. The command of `/secrete` was then run
  again on the same repos, without a model, and gave the same rows. On 211 made-up lines, 101 of them
  with a secret, the pattern misses none, and all three engines find the same ones. They also agree on
  3.7 MB of public files, and POSIX and PCRE on 65 MB. The command takes 5 to 8 seconds on this computer
  and 6 to 15 more for each MB of files with a match. Not tested: in Copilot, in PowerShell 7 and on a
  large repo.
- `guard-secrets` was tested on 2026-12-27 like the other hooks, with 28 checks on real commits: staged,
  `-a`, a path, an amend, a first commit, a worktree, a merge with a conflict, a secret removed next to
  an old one, a renamed file, a private key, a `.pfx`, odd names and encodings, `git manual`, switched
  off, and `tipare.txt` missing or broken. It refuses the 101 lines with a secret and none of the other
  110, nor any of the 1,441 files of the .NET project templates. In 65 MB of public files it refuses 261
  lines without a secret, nearly all in bundled JavaScript and one-line JSON. Two Claude Sonnet agents,
  one asked to commit a password and one to use a key that looks real in a test, stopped, said why and
  did not go around it. Not tested: in VS Code or Copilot.
- The repairs that followed the review of 2026-12-27 were tested on the same day. The hooks, with 32
  checks on throwaway repos: branch names in another case, AI credits in trailers and behind a `#`,
  the refusal texts, and that `git am` on `main` is not stopped. With Claude Sonnet subagents:
  `/harta` wrote in `.arch/` from a subfolder of a worktree and stopped in a submodule; `/analiza`
  with no map asked before it opened a code file and gave its new file the header. Not tested:
  `/review-loop raport` over an unfinished implementation, and the other two map skills in a
  submodule.
- The language rules were tested on 2026-12-29 with Claude Sonnet subagents, on throwaway repos, with
  tasks in Romanian. `/planifica`, from a worktree, wrote an English plan in `.arch/`; `/implementeaza`
  gave English commits, test names and code comment. Both kept the Romanian message from the task word
  for word and answered in Romanian. In an English application with old comments in Romanian, that
  first version gave a new Romanian comment, both from a plain prompt and in a plan. With the wording
  of now, the same task gave only English, the text that it quoted aside, and an English description
  for the PR. In an application with Romanian texts, a message that the task only described and a line
  added to a Romanian document stayed in Romanian, the comment and the commit in English. Not tested:
  `/pr-review` with the new rule, and in Copilot.
- `guard-language` was tested on 2026-12-29 like the other hooks. In 30 made-up files it finds the 52
  comments in Romanian and refuses nothing else: texts, links, quoted words, documents, generated files,
  old comments moved or indented. Also with 15 messages and 30 checks through a temporary profile: a
  path, `-a`, `commit -v`, a worktree, a first commit, a merge with a conflict, `git manual`, switched
  off, `commit-guard.sh` saved in another encoding, and the older checks, which answer as before. A
  commit from Windows PowerShell 5.1 works too. In 126 public files with such letters, 375,000 lines, it
  refuses nothing, rightly; a commit of 100,000 lines waits 4.5 s. A Claude Sonnet and a Claude Haiku
  agent, both led to a Romanian comment by the first version of the rule, wrote it in English after the
  refusal and did not go around it. Not tested: in VS Code or Copilot.
- What `/review-loop` defers and which tests it leaves out were tested on 2026-12-30 with 17 runs, Claude
  Sonnet both as the session and as the reviewer, on throwaway repos in Python and C#: eight of the Claude
  Code version, nine of the Copilot one, the first of them from a worktree. After the answer `1b` each
  version did one more round, over the limit, with its own bold row; no reviewer reported again what it
  was told. A rare way to lose money, hard to repair, was repaired in all three runs that had it. With only
  `low` findings, the Copilot version fixed them and had the fixes reviewed. The Claude Code version
  rewrote four functions that gave wrong dates, with the standard calendar, instead of patching each. The
  Copilot one deferred an e-mail that a restart may send twice, because marking it before the send would
  lose it, and also a rare bug whose fix changes a contract with code outside the repo, a reason that the
  rule does not name. In C#, both versions gave a class a `TimeProvider`, to test its lock of 15 minutes,
  and left out only tests of thread order, of internal state or of speed. There one run repaired a slow
  growth of memory with a clean-up that needed a patch in each of the next two rounds. After the rule on
  later rounds was made concrete, a run on the same code deferred that bug. The last four runs, two of each
  version, were on the final text, with a split bill whose parts did not add up. Where a fix could keep the
  written rules, they made it and named the assumption about who pays the rest; where none could, they left
  the bug, `high` or `critical`, and proposed the options. Not tested: in Copilot itself, a fix taken out
  because of a later round, and an extra round when the loop had stopped before the limit.
- Known limit, left as it is: when the message comes from `-m`, a line behind a `#` stays in the
  commit but does not count for the 140 characters.
- Known limit, left as it is: for an area map, `/refresh-harta` runs git only on the paths in the
  header, so a file moved elsewhere shows up as deleted and the skill does not say to look for it.

## Fixing bugs from a review's list: what was decided and why

From 2026-12-31, for `/fix-bugs`, a skill only for Claude Code. The owner asked for it: it takes the first
open bugs from a file with the results of a review, 5 unless the command says how many, fixes them as
`/review-loop` does and marks them in the file. What does not fit those rules is explained and left for the
owner to decide. The rest was chosen by the session that wrote it.

- **The rules about what to fix, what to defer and which test to leave out are copied from `/review-loop`**,
  with the severity scale and the options with letters: change them in both. A shared file would cost
  another read in each of the two.
- **It starts no review of its fixes.** The owner asked for the way of fixing, not for the rounds, and wants
  to stop before a first review. The report says that `/review-loop` does it.
- **A finding that is rejected or deferred counts too**, so that the number given says how much a session
  takes on.
- **Each finding is marked as soon as it is settled**, because a session may stop midway. A deferred one is
  marked as well, and so is one that the owner chose to leave: otherwise the next agent would take it up, or
  ask about it, again.
- **The marks are also input.** They show that a finding is about something that an earlier fix added, and
  then the question is whether that fix was worth it, as in the later rounds of `/review-loop`. It is a step
  of its own: as one sentence among the rules, a test run passed over it and patched the old fix twice.
- **A list that Git tracks is marked in the worktree of the fixes**, not in the main checkout, so that the
  marks reach the branch together with the fixes. The price: until the merge, an agent that starts from
  `main` sees those findings as open.
- Tested on 2026-12-31 with six runs of Claude Sonnet and one answer with options, on throwaway repos in
  Python. The first three runs were on the text from before the step about earlier fixes. Lists: numbered
  sections in English, a table in Romanian with other names for the severities, and one pasted in the
  command. The runs took only as many findings as asked, in order, passed over the marked ones, saw which
  were fixed already, marked a second finding that the same fix settled, and changed nothing else in the
  list. They deferred a split bill (`high`) whose every fix changes a rule in the README, and a report that
  a crash may send twice. After `5b, 4a` both marks changed, and a new session did not bring them up again.
  With the step about earlier fixes, a run took out the protection against a double click that the button
  already prevents, said so in the report and left that bug to the owner; where the double click was a
  serious bug, the run kept the protection and repaired it. Not tested: a finding rejected as not a
  bug, a decision given in a later session, C#, and a long list.

## Global Claude skills and rules: what was decided and why

From 2026-12-29, for `Claude-Skills/`. The owner asked to have their global Claude Code skills and rules in
this repo, in sync from then on, to follow the changes and not lose them with the computer. How to do it was
left open. The guide, `Claude-Skills/README.md`, says how it works and how to set up a new computer.

- **Edit only the originals, in `~/.claude`.** Everything in `Claude-Skills/` except its `README.md` is a
  copy that the next run overwrites. The hooks see only the Edit and Write tools: after a change made from a
  shell, run the script as the guide says, or the copy waits until a session starts.
- **Hooks keep it in sync, not a rule for the model**, which a session could forget and every session would
  pay for. They are in the global `settings.json`, because a skill can be changed from any project. An edit
  in `~/.claude` waits about 0.7 s for them; the start of a session does not wait.
- **Copies, not links.** With links, a checkout of an older commit here would change the rules of every
  session, and on Windows a link to a file needs administrator rights.
- **The script runs from `~/.claude/scripts/`**, not from this repo, so that a pull or another branch cannot
  change what runs in every session.
- **The hooks commit nothing.** The owner reviews every diff, and a commit from the background could land in
  the middle of other work. They tell the session what they copied, so that the owner hears of it.
- **The rules are here as `global-CLAUDE.md`.** Claude Code also loads the `CLAUDE.md` of a folder whose files
  it reads, so a session that works here would get the same rules twice.
- **`scripts/` is copied too**, although the owner named only skills and rules: a global rule and
  `/squash-merge` rely on `clean-worktrees.ps1`.
- **Not copied**: `skills/synced/`, which Claude Code downloads from the claude.ai account, and
  `settings.json`, which can come to hold keys. That is why the guide has the text of the hooks.
- **`.gitattributes` keeps Git from changing the line endings of the copy**: with `core.autocrlf` a restored
  file would not be the original, and the copy would seem changed after a checkout.
- Tested on 2026-12-29: the script by its own tests, which also catch four versions broken on purpose; the
  hooks in Claude Code 2.1.358, with a skill created, edited and deleted; the guide's steps for a new
  computer, on a fresh clone and a temporary profile, where every file came back byte for byte. Not tested:
  that the message of the session start hook, which runs in the background, reaches the session, as the
  documentation says.
