---
name: review-loop
description: Review the branch's diff with a fresh subagent, fix what is worth fixing, have the fixes reviewed again, and repeat until nothing worth fixing remains or the round limit is hit; then report the findings per round and severity, with the bugs left for the user to decide. Only when the user types /review-loop.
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

The aim: settle as much as possible on your own, without asking the user, and keep the code clean.
How hard a fix is does not count. An easy one is never skipped, however small the finding. A hard
one is worth making when the bug matters to the people who use the application, or when it leaves
the code cleaner and easier to maintain. Leave to the user only what would turn the code into a mess
for little gain, and what would change the rules of the application.

When the review comes back:

1. Check each finding against the code yourself. A reviewer can be wrong: mark each one
   **confirmed** or **rejected** (with a one-line reason). You may change a severity, with a
   reason. Record the counts for the report.
2. Among the confirmed findings, pick the ones to **defer**, by the rule below: they stay unfixed
   and the user decides about them at the end. Do not stop to ask; the loop goes on with the rest.
3. If no confirmed finding is left to fix, the loop ends: go to step 6.
4. If this was the last round allowed, fix the confirmed findings as in point 5, run the build and
   the tests, and go to step 6; the report says those fixes were not reviewed.
5. Otherwise fix, as simply and cleanly as you can, every confirmed finding that you did not defer,
   the `low` and `nit` ones included, and have the fixes reviewed (step 5). The project's rules hold
   for every fix (a failing test first where they ask for one, the build and the tests green after
   it), with the one exception below.
   `nit` ones don't touch actual code, so they can always be fixed safely: when they are the only
   ones fixed, the loop ends without another round.

### Which findings to defer

Only two kinds. The first: the fix costs the code more than the bug is worth, so both are true:

- **The bug hardly matters to the people who use the application**: the finding is `low`, or the bug
  shows up only in a rare case and does little harm then. A `critical` or `high` finding is never of
  this kind, and you never lower a severity to make it fit.
- **The fix makes the code uglier and much harder to maintain**: even the simplest real fix you can
  find means checks spread over several places, or a state or mechanism only for this case, with
  bugs of their own. Look beyond what the reviewer suggests: simplifying the code counts as a fix,
  trading the bug for another one does not. One more `if`, or a few lines in one place, is never too
  much.

If only one is true, fix the bug. Ask both questions again while fixing and in every later round.
When a round finds bugs in a state or a mechanism that an earlier fix added, do not patch it by
reflex: if the bug it was made for hardly matters, take the whole fix out and defer that bug.

The second: every real fix changes what the application is meant to do, such as a rule in its
documentation or its requirements. The user decides that, whatever the severity, so look first for a
fix that keeps the rule. Where nothing says what should happen, as for the average of no orders,
there is no rule to change: choose the simplest behaviour that makes sense, and say in the report
what you assumed.

### Which test not to write

By default, write the test that reproduces the bug. Changing the production code to make it testable
is normal, and so is the scaffolding that a test needs, as long as both are clean and easy to
maintain.

Leave the test out, even where the project's rules ask for one, only when the test itself would have
to measure something that is hard to measure: real timings, internal states, a case that is extremely
hard to reproduce, such as one exact order of threads. Such a test is flaky, or breaks at every change
of the code. See first whether more testable code makes it easy to measure: a timing is easy to check
when the test controls the clock. When you do leave a test out, fix the bug all the same, check the
fix in another way and note the missing test for the report. The rules about existing tests stay as
they are.

## 5. Next round: only the fixes

1. Before fixing, take a snapshot `S` (= the tree that was just reviewed; for round 2 it is `T0`).
2. Fix, run the project's build and tests, then take a snapshot `F`.
3. Start a new fresh subagent (same model and effort) with the prompt of step 3, changed so that
   the change under review is `git diff <S> <F>`, the fixes of the previous round's findings, with
   `git diff <B0> <F>` given only as context for what the branch does. List the findings it
   fixes, one line each, so it can also judge whether each fix is right and complete. List the
   deferred findings and the tests left out as well, as known and left that way on purpose, or it
   will report them again. Ask it to report defects in or caused by the fixes only.
4. Go back to step 4 with its findings.

## 6. Report

In the user's language. First a table, one row per round:

| Round | Reviewed | Critical | High | Medium | Low | Nit | Rejected | Fixed | Deferred |
|---|---|---|---|---|---|---|---|---|---|

- Reviewed: "whole diff" for round 1, "fixes of round N" after that.
- Critical to Nit: the confirmed findings of that round, by severity. Rejected: the reviewer's
  findings you judged wrong. Fixed and Deferred: how many of the confirmed ones you fixed, and how
  many you left for the user to decide; together they are all of them.

Then:

- Why the loop stopped: nothing left to fix, or the round limit, and in that case which fixes were
  never reviewed.
- Each rejected finding: one sentence and the reason.
- Each test left out: the bug it was for, why, and how you checked the fix instead.
- What was not run or not verified.

Last, if there are any, the **deferred findings**, numbered, most severe first. The user decides from
this text alone, without opening the code, so for each one say in plain words:

- the severity, `file:line` and the defect, in one sentence;
- when it happens: the concrete case, and how likely it is;
- what it means if it stays: what goes wrong then, for whom, and whether anyone would notice;
- the options: **a)** leave it as it is; **b)** fix it: what that takes, what it complicates or puts
  at risk, and what the application would do differently; **c)** simplify something (the code, the
  behaviour or the requirement) so that the case cannot happen or no longer matters, such as refusing
  the input with a clear error, and what is given up for it. If nothing can be simplified, say so;
- which option you recommend, and why.

End with the question: which ones to fix, and with which option (`1c, 3b` is enough as an answer).
Fix none of them before the answer.

## 7. One more round, for what the user chose

When the user picks findings to fix out of those left unfixed:

1. Fix them with the option they chose, by the rules of step 4.
2. Have these fixes reviewed: one more round, as in step 5, even if the round limit was reached. `S`
   is the last tree that was reviewed, so the round also covers fixes no round has seen yet. Tell
   the reviewer which option the user chose for each finding, so that it does not report what was
   given up on purpose.
3. Go on from step 4 with what it finds: if the limit still allows a round, the loop continues; if
   not, this was the last one.
4. Report as in step 6, in the same table: the rows of the earlier rounds as they were, and a new
   row for this round, in bold. Its numbers count only what this review found, and Reviewed says
   what the round was for: "fixes chosen by the user after the loop: 1c, 3b". Below the table, only
   what is new.
