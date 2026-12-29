---
name: squash-merge
description: Squash the commits of the current task branch into one commit on the task branch itself, then bring it into the base branch by a fast-forward (or, when asked, an ordinary merge commit) and delete the task branch. Never rewrites the base branch's history. Works in any repository and follows that project's own rules. Only when the user types /squash-merge.
argument-hint: "[base=<branch>] [no-ff] [message...]"
disable-model-invocation: true
---

# Squash merge

Arguments: `$ARGUMENTS`

The user typing `/squash-merge` is their approval for this one merge of this one branch, nothing
more. The result: the task branch is squashed to exactly one commit whose parent is the base's
tip, and the base is fast-forwarded to that commit, so the base gains exactly one commit and its
history stays a straight line. With the word `no-ff` the base instead gains an ordinary merge
commit whose first parent is the base's old tip and whose second parent is the squash commit.
The squash is the only history that is rewritten, and only on the task branch.

## The base branch's history is never rewritten

This rule wins over everything else in this skill and over any step that seems to need it.
Rewriting means removing or replacing a commit the base already holds. A fast-forward does
neither: it only moves the base forward onto commits that already descend from its tip, so every
commit the base held stays, with the same hash, in the same order. A merge commit only adds one.

On the base branch, the only commands that may change it are `git merge --ff-only`,
`git merge --no-ff` (with `no-ff` only) and `git merge --abort`. Never, on the base or aimed at
it: `git reset` (any mode), `git rebase`, `git commit --amend`, `git branch -f`,
`git update-ref`, `git fetch` into its ref, `git push` (any kind), `git cherry-pick` or
`git revert` (those add commits the user did not ask for), and never a plain `git merge` without
`--ff-only` or `--no-ff`, which picks its kind by itself. If anything goes wrong after the base
moved, do not undo it: report and stop; the owner decides. Before the merge, note the base's tip;
after it, check that it is still in the base's history (step 6).

The project's own rules (`CLAUDE.md`, `.claude/rules/`, its skills, its ADRs) win over the rest
of this skill wherever they speak: the commit message form, the gate, timeouts, where worktrees
live, whether merged branches are deleted. A worktree folder in `.claude/worktrees` is the
exception: it is always left to the cleanup script (step 7), whatever the project says. Read what
they say about commits, merges and branches before step 4. Never push, never `--no-verify`, never `git reset --hard`,
never `--force`.

## 1. Read the arguments

- **Base**: `base=<branch>`. Not given: `main` if it exists, else `master`, else the branch
  `origin/HEAD` points to.
- **Kind**: the word `no-ff` asks for a merge commit. Not given: a fast-forward.
- Anything else is the **message** of the squash commit, used as given if it fits the project's
  rules; not given, you draft it in step 4.

Say in one line what you understood: task branch, base, kind, message if given.

## 2. Where we are

From the folder the session works in:

- `git branch --show-current` is the **task branch**. Stop if it is empty (detached HEAD) or is
  the base itself.
- `git status --porcelain` is empty. Otherwise stop: the work is not committed yet (the
  project's wrap-up, if it has one, comes first).
- `git rev-list --count <base>..HEAD` is at least 1. Zero: nothing to merge; say so and stop.
- `git rev-parse --abbrev-ref <task branch>@{upstream}`: if the task branch has an upstream,
  squashing makes it diverge from what was pushed; stop and ask the user before going on.
- Note the **old tip**: `git rev-parse HEAD`. It is the way back for every step on the task
  branch.
- `git worktree list --porcelain`: note which folder has the base checked out, if any (the
  **base folder**), and whether the task branch is in a linked worktree. If the project's rules
  forbid commits on the task branch in the folder you are in (some refuse a session's commit in
  the main checkout), stop and say where the work must move.

## 3. Bring the base in, if it moved

`git merge-base --is-ancestor <base> HEAD`. If it fails, the base has commits the branch lacks:
`git merge <base>` on the task branch (the project's merge hooks run). This is the only place
conflicts are resolved, so they never have to be resolved on the base. On conflicts, resolve
them, `git add` the files and conclude with `git merge --continue`; a conflict where the two
sides meant different things is a question for the user. A red gate here: stop and report.
The base itself is only read in this step.

## 4. Squash, on the task branch

If `git rev-list --count <base>..HEAD` is already 1 and `git merge-base <base> HEAD` is the
base's tip, the branch is already one commit on the base's tip: skip this step, say so, and use
that commit as the squash commit. Otherwise:

1. Draft the message, unless one was given: one line saying what the task did and why, from
   `git log --format=%s <base>..HEAD` and the plan the task followed, if any; in the form the
   project's rules require (length, language, no trailers where they forbid them). Show it.
2. The **fork point**: `git merge-base <base> HEAD`. After step 3 it is the base's tip.
3. `git reset --soft <fork point>`, run on the task branch only (check again that
   `git branch --show-current` is the task branch, not the base). The index and the files keep
   the branch's whole tree; only the task branch now points at the fork point.
4. `git commit -m "<message>"`. The commit hooks run the project's gate: give the command the
   timeout its rules ask for (10 minutes if they say the gate takes minutes). If the project's
   rules name a gate but it has no commit hook that runs it, run that gate first.
   If the commit is refused or the gate is red: `git reset --soft <old tip>` puts the task
   branch back exactly as it was; report and stop.
5. Check: `git diff <old tip> HEAD` prints nothing, and `git rev-list --count <base>..HEAD` is 1.
   Otherwise `git reset --soft <old tip>` (on the task branch), report and stop.

The squash commit's parent is the base's tip, so the gate that ran on it verified exactly the
tree the base becomes by a fast-forward. A fast-forward makes no commit, so no commit or
merge-commit hook runs the gate again: that gate is the one that counts. Only `post-merge` runs,
after the base has moved.

## 5. Bring the squash commit into the base

1. Find where to merge:
   - **Base folder exists** (the base is checked out somewhere): its `git status --porcelain`
     must be empty, else stop and say so.
   - **Base checked out nowhere**: `git worktree add "<scratch folder>/base-merge" <base>`, a
     temporary worktree used only for this merge; it is the base folder from here on.
2. Note the **old base tip**: `git -C "<base folder>" rev-parse HEAD`.
3. The merge, by kind:
   - **Fast-forward** (default): `git -C "<base folder>" merge --ff-only <task branch>`. No
     message is needed, and no commit or merge-commit hook runs; `post-merge` does (step 7).
   - **`no-ff`**: `git -C "<base folder>" merge --no-ff --no-edit <task branch>`. Git's default
     message (`Merge branch '<task branch>'`) is used unless the project's rules require another
     form; then pass it with `-m`. The project's merge hooks run the gate on the merged tree:
     give the command the same timeout as the commit in step 4.
4. If the fast-forward is refused (the base moved since step 3), or a `no-ff` merge stops on
   conflicts or a hook refuses it (`git -C "<base folder>" merge --abort` first, which leaves the
   base exactly at the old base tip): go back to step 3 on the task branch (bring the base in,
   squash again onto the new fork point), then merge again. A red gate that is not about the
   base moving: report and stop.

Never fall back to a rebase, a reset or any other way of moving the base, and never to a plain
`git merge` without `--ff-only` or `--no-ff`.

## 6. Check the base

- **Fast-forward**: `git rev-parse <base>` is the squash commit of step 4, and
  `git rev-parse <base>^` is the old base tip.
- **`no-ff`**: `git rev-parse <base>^1` is the old base tip, `git rev-parse <base>^2` is the
  squash commit of step 4, and `git diff <base>^2 <base>` prints nothing: the base now holds
  the task branch's tree.
- Both: `git merge-base --is-ancestor <old base tip> <base>` succeeds.

If any check fails, do not touch the base: report what you see and stop; the owner decides.

## 7. Clean up

1. If step 5 made a temporary worktree: `git worktree remove "<scratch folder>/base-merge"`.
2. Unless the project's rules say to keep merged branches: if the task branch is checked out in
   a linked worktree, release it with `git switch --detach` inside that worktree.
   - A worktree in a `.claude/worktrees` folder: leave the folder, even where the project's
     rules or its `/wrap-up` say to remove it, and never run `git worktree remove` on it. The
     global `post-merge` hook (`clean-worktrees.ps1`) deletes it at the next merge in this
     repository's main checkout, once it is released and nothing in it is uncommitted. The
     merge of step 5 already ran that hook, while this worktree was still on its branch: its
     output names the worktrees released earlier that it deleted. To keep this one past the
     next merge, lock it: `git worktree lock --reason "<why>" <path>`.
   - A worktree elsewhere: remove it (`git worktree remove <path>`, run from outside it) only
     when the project's rules say merged worktrees are removed; otherwise leave it.
3. `git branch -d <task branch>`. It succeeds, as the branch is now in the base. Never `-D`
   unless the user asks.

## 8. Report

- The kind of merge, the squash commit's message and hash, the merge commit's hash for `no-ff`
  (`git rev-parse --short <base>`), and the files the merge brought in
  (`git diff --stat <old base tip> <base>`).
- The task branch's old tip, and that the individual commits it held are on no branch any more:
  they can be brought back with `git branch <name> <old tip>` until git's garbage collection
  removes them (about two weeks by default). The base's history was only added to.
- What was cleaned up and what was left (branch, worktree folders), and what the `post-merge`
  hook deleted or could not delete, as the merge output says (lines that start with
  `clean-worktrees:`).
- Nothing was pushed.
