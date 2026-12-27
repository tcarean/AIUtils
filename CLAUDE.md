# AIUtils

Personal AI tools. `GithubCopilot-Skills/` holds the owner's setup for GitHub Copilot in VS Code: seven
skills (`/harta`, `/analiza`, `/planifica`, `/implementeaza`, `/review-loop`, `/pr-review`,
`/refresh-harta`), the personal rules loaded in every session (`copilot-instructions.md`), three Git
hooks (`git-hooks/`) and the guide, `README.md`. `Notes/` holds a Git cheat sheet.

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
  languages. The skills and the guide are in Romanian; plans have no set language.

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
- The repairs that followed the review of 2026-12-27 were tested on the same day. The hooks, with 32
  checks on throwaway repos: branch names in another case, AI credits in trailers and behind a `#`,
  the refusal texts, and that `git am` on `main` is not stopped. With Claude Sonnet subagents:
  `/harta` wrote in `.arch/` from a subfolder of a worktree and stopped in a submodule; `/analiza`
  with no map asked before it opened a code file and gave its new file the header. Not tested:
  `/review-loop raport` over an unfinished implementation, and the other two map skills in a
  submodule.
- Known limit, left as it is: when the message comes from `-m`, a line behind a `#` stays in the
  commit but does not count for the 140 characters.
- Known limit, left as it is: for an area map, `/refresh-harta` runs git only on the paths in the
  header, so a file moved elsewhere shows up as deleted and the skill does not say to look for it.
