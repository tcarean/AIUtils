# Rules for every project

These apply in every project, beside each project's own `CLAUDE.md`. The first three were set on
2026-12-01: the first two to spend fewer tokens, the third to keep secrets out of history. The
fourth was added on 2026-12-02, also to spend fewer tokens. The fifth was added on 2026-12-12, to
keep a merge one command. The sixth was added on 2026-12-22, so that finished worktrees stop
filling the disk.

- **One task per session.** When a new task comes up while the current one is done or waiting for
  its merge, propose it as a session of its own, with a complete brief, rather than doing it in the
  same long conversation. A long session resends its whole history on every step.
- **Write files directly.** Write text, docs and code with the editing tools (Edit, Write), never
  through Python or other scripts whose string literals read `\b`, `\n`, `\0` and the like as
  escapes and leave control characters in the file. Scripts are still fine for mechanical edits
  across many files at once, but never for text that holds backslashes, such as Windows paths.
- **Never store secrets in a repository.** Passwords, API keys, tokens, connection strings with
  credentials, private keys and certificates never go into a tracked file, a commit, a commit
  message, a test fixture or a sample config, not even for a moment: git keeps them in history
  after the file is fixed. Read them at run time from an environment variable, the user's secret
  store or a file outside the repository (or one listed in `.gitignore`), and commit only a
  placeholder that names where the value comes from. Before a commit, look at the diff for
  anything that resembles a secret; if one is found, or was committed already, stop and tell the
  owner, who decides how to rotate it and clean the history.
- **Stop before the first code review.** When the work of a task is committed with the project's
  checks green and its first code review comes next, stop and say so: what is committed, and that
  the review is next. The owner may compact the context first; run the review when they say to go
  on. That is the moment to compact: everything that matters is in the repository, and the review
  reads the diff afresh. Once a review has run, its fixes and any review after them go on without
  that stop. A task of several stages stops once, before its review. Where a project's own process
  says to review right after the commit, this stop still comes first. A review the owner asks for
  themself has no stop: `/review-loop` runs its rounds without a pause, from the end of the task
  it was given to its report, and so does any request that names the reviews to run.
- **Make worktrees with git, not with the tool.** When a task gets its own git worktree, make it
  with `git worktree add`, in the place and under the name the project's rules give, and never
  call the `EnterWorktree` tool. The session stays in the main checkout and works in the worktree
  through paths and `git -C "<worktree>"`. `EnterWorktree` isolates the session in the worktree:
  every git command aimed at the main checkout is then refused, so a merge into the branch checked
  out there needs a detach, an `ExitWorktree` and a question to the owner first. A session that
  is isolated all the same (it was started inside a worktree) says so before the merge and asks
  whether the owner runs the merge by hand or the session leaves the worktree to run it.
- **Leave merged worktrees to the cleanup script.** After a merge, release the task's worktree
  with `git switch --detach` inside it and leave its folder where it is. At the next merge in that
  repository's main checkout, the global `post-merge` hook (`hook.clean-worktrees` in the global
  git configuration) runs `C:\Users\User\.claude\scripts\clean-worktrees.ps1`, which deletes a
  worktree in a `.claude/worktrees` folder only when it is on no branch, its commit is in the
  main checkout's branch, nothing in it is uncommitted or untracked, and it is neither locked nor
  in use. Never run `git worktree remove` on a folder in `.claude/worktrees` by hand, even where
  the project's `/wrap-up` allows it: on Windows a read-only folder or an open file stops it
  halfway, and git forgets the worktree with most of its files still on disk. To keep a
  worktree, lock it (`git worktree lock --reason "<why>" <path>`), and unlock it when it may go.
  Run by hand without `-Delete`, the script lists what it would delete and why it keeps the rest.
