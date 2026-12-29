---
name: review-loop
description: Review the branch's diff with a fresh subagent, fix what it finds, have the fixes reviewed again, and repeat until only ignorable findings remain or the round limit is hit; then report the findings per round and severity. Only when the user types /review-loop.
argument-hint: "[opus|sonnet|haiku|fable] [low|medium|high|xhigh|max] [rounds] [base=<branch>] [task...]"
disable-model-invocation: true
---

# Review loop

Arguments: `$ARGUMENTS`

## 1. Read the arguments

Each word is recognised by what it is, in any order:

- **Model** of the reviewer: `opus`, `sonnet`, `haiku` or `fable`. Not given: omit `model`, so the
  reviewer runs on this session's model.
- **Effort** of the reviewer: `low`, `medium`, `high`, `xhigh` or `max`. Not given: `high`.
- **Rounds**, a whole number from 1 up: the most review rounds, the first one on the whole diff
  included. Not given: `3`.
- **Base**: `base=<branch>`. Not given: `main` if it exists, else `master`, else the branch
  `origin/HEAD` points to.
- Anything else is the **task**. If there is one, or an implementation is still under way in this
  conversation, finish it first, as the project's own rules say (tests, build), and start the loop
  only when it is done. With no task and nothing under way, review what is already on the branch.

Say in one line what you understood: model, effort, rounds, base, and the task if any.

## 2. Snapshots

The reviews compare snapshots of the working tree, which include uncommitted and new untracked
files and leave the real index untouched. Take one with the Bash tool, from the repository root:

```bash
idx="$(mktemp -u)"; GIT_INDEX_FILE="$idx" git add -A && GIT_INDEX_FILE="$idx" git write-tree; rm -f "$idx"
```

It prints a tree id. Note it; never stage, stash, reset or commit for the loop's sake (commits
follow the project's own rules, as they would without this skill).

- `B0` = `git merge-base <base> HEAD`.
- `T0` = a snapshot once the implementation is done.
- If `git diff --stat B0 T0` is empty, there is nothing to review: say so and stop.

## 3. Round 1: the whole diff

Start a fresh `general-purpose` subagent with the Agent tool, with the model and effort from step 1
(not a fork: the review must not be anchored on your reading). Give it the code, not your view of
it. Its prompt:

> You are reviewing a change for bugs. Read-only: do not edit, stage or commit anything.
> The change is `git diff <B0> <T0>` in `<repository path>`; the files on disk are the state of
> `<T0>`, so read around the diff for context. The project's rules are in its `CLAUDE.md` (and
> the files it says to load), if any.
> Report only defects: wrong results, crashes, data loss, security holes, races, leaks, broken
> contracts, unhandled failures, a project rule broken. No style, naming or taste. Report a
> finding only if you can name a concrete input or state that makes it go wrong.
> Give each finding a severity:
> - critical: data loss or corruption, a security hole, a crash or a silently wrong result on a
>   normal path.
> - high: wrong behaviour in a realistic case, a broken contract, a leak or race that will happen.
> - medium: wrong in an edge case that can plausibly happen, a failure that goes unreported, a
>   project rule broken.
> - low: safe to ignore: an unlikely edge case with a harmless effect, a  small inefficiency.
> - nit: a misleading comment, documentation problem
> Answer with a numbered list, most severe first; for each: severity, `file:line`, the defect in
> one sentence, the failing scenario, and the fix you suggest. If there is none, say "No findings".

## 4. Handle the findings

When the review comes back:

1. Check each finding against the code yourself. A reviewer can be wrong: mark each one
   **confirmed** or **rejected** (with a one-line reason). You may change a severity, with a
   reason. Record the counts for the report.
2. If no confirmed finding is above `low`, the loop ends: go to step 6.
3. If this was the last round allowed, fix the confirmed findings as in point 4, run the build and
   the tests, and go to step 6; the report says those fixes were not reviewed.
4. Otherwise fix every confirmed finding above `low`. A `low` one is fixed only if the fix is
   trivial and safe; otherwise it is listed in the report. The project's rules hold for every fix
   (a failing test first where they ask for one, the build and the tests green after it).
   `nit` don't touch actual code so they can always be fixes safetly.

## 5. Next round: only the fixes

1. Before fixing, take a snapshot `S` (= the tree that was just reviewed; for round 2 it is `T0`).
2. Fix, run the project's build and tests, then take a snapshot `F`.
3. Start a new fresh subagent (same model and effort) with the prompt of step 3, changed so that
   the change under review is `git diff <S> <F>`, the fixes of the previous round's findings, with
   `git diff <B0> <F>` given only as context for what the branch does. List the findings it
   fixes, one line each, so it can also judge whether each fix is right and complete. Ask it to
   report defects in or caused by the fixes only.
4. Go back to step 4 with its findings.

## 6. Report

In the user's language. First a table, one row per round:

| Round | Reviewed | Critical | High | Medium | Low | Nit | Rejected | Fixed |
|---|---|---|---|---|---|---|---|

- Reviewed: "whole diff" for round 1, "fixes of round N" after that.
- Critical to Low: the confirmed findings of that round, by severity. Rejected: the reviewer's
  findings you judged wrong. Fixed: how many of that round's findings you fixed.

Then:

- Why the loop stopped: only ignorable findings left, or the round limit, and in that case which
  fixes were never reviewed.
- Each finding left unfixed (the `low` ones, any above them at the round limit): severity,
  `file:line`, one sentence.
- Each rejected finding: one sentence and the reason.
- What was not run or not verified.
