---
name: fix-bugs
description: Take the first findings that are still open (5 by default) from a file with the results of a code review, fix the ones worth fixing by the rules of /review-loop, mark each one in the file so that later agents know what was done, and explain the ones left for the user to decide. Only when the user types /fix-bugs.
argument-hint: "<file with the findings> [count|all] [which ones, or other instructions...]"
disable-model-invocation: true
---

# Fix bugs from a review

Arguments: `$ARGUMENTS`

The file named in the arguments holds a list of problems found by a code review. Take the first 5
that are still open and settle them: fix what is worth fixing, without making a mess of the code.
Then mark them in the file, so that the agents who work on the list later know what was done.

## 1. Read the arguments

- **List**: the path of the file, or just its name, which you then look up in the repository. No
  file, or more than one that fits: ask. If the list itself is pasted instead of a file, work in the
  same way and give the marks in the report.
- **Count**: a whole number, or `all`. Not given: `5`.
- Anything else narrows the choice (`only the high ones`, `12 and 15`) or adds an instruction.

A finding is **open** if nothing in the file says what became of it. One that was fixed, rejected,
left as it is or left for the user to decide is not open, whoever marked it.

Take the open findings in the order of the file. Each one counts, however it ends: do not take
another in place of one that you reject or defer. A finding that the user names is taken even if it
is marked; when they also say how to fix it, go straight to step 5 with it.

Say in one line what you understood: the file, and the findings you take.

## 2. Settle the findings

The aim: settle as much as possible on your own, without asking the user, and keep the code clean.
How hard a fix is does not count. An easy one is never skipped, however small the finding. A hard
one is worth making when the bug matters to the people who use the application, or when it leaves
the code cleaner and easier to maintain. Leave to the user only what would turn the code into a mess
for little gain, and what would change the rules of the application.

Read the whole list first, with the marks of earlier runs. Then, for each finding:

1. Check it against the code yourself. The list can be wrong, or older than the code: lines move,
   and the bug may be gone already. The finding is **confirmed**, **rejected** (with a one-line
   reason) or **already fixed**.
2. Give a confirmed finding a severity from the scale below, if the list has none or uses another
   scale. You may change the one it has, with a reason.
3. Is it about a state or a mechanism that an earlier fix added? The marks show what was added and
   for which bug. Then do not patch it by reflex, not even with a few lines: judge that earlier bug
   first. If it hardly matters to the people who use the application, take its whole fix out, with
   the test made for it. This finding is then fixed, and the earlier bug is one to defer: change its
   mark and explain it in the report. A fix that the user chose stays.
4. If it is one to **defer**, by the rule below, leave it unfixed: the user decides about it at the
   end. Do not stop to ask; go on with the rest.
5. Otherwise fix it, as simply and cleanly as you can, `low` and `nit` included. The project's rules
   hold for every fix (a failing test first where they ask for one, the build and the tests green
   after it), with the one exception below. Commits follow the project's own rules too, as they
   would without this skill.
6. Mark it in the file (step 3) before you go on to the next one.

If a fix also settles another open finding of the list, check that in the code and mark it too.

The severities:

- critical: data loss or corruption, a security hole, a crash or a silently wrong result on a normal
  path.
- high: wrong behaviour in a realistic case, a broken contract, a leak or race that will happen.
- medium: wrong in an edge case that can plausibly happen, a failure that goes unreported, a project
  rule broken.
- low: safe to ignore: an unlikely edge case with a harmless effect, a small inefficiency.
- nit: a misleading comment, a documentation problem.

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

If only one is true, fix the bug. Ask both questions again while fixing.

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

## 3. Mark the file

Mark each finding as soon as it is settled, not all of them at the end: the session may stop midway.
A fix is marked only after the build and the tests are green.

Use the file's own way of marking, if it has one: a checkbox, a status column, the marks of an
earlier run. Otherwise add one line at the end of the finding, in the language of the file (in a
table, a new column):

> **Status: fixed** (2026-01-31): `Parse` now refuses a negative count; test `Parse_NegativeCount`.

| Status | What the mark says, in one or two sentences |
|---|---|
| fixed | what changed and where, the test, and what you assumed, if anything |
| already fixed | where the code handles it now |
| not a bug | why |
| waits for the user's decision | why it was not fixed, and the option you recommend |
| left as it is, decided by the user | why, if they said |

Write the mark for an agent who sees only the file and the code, not this conversation. Change
nothing else in the file: the text, the order and the numbers of the findings stay.

A list that Git tracks is marked in the checkout where you make the fixes, so that the marks travel
with them, and in the same commit, if you commit. Any other list is marked where it is.

## 4. Report

In the user's language. First a table, one row per finding taken, in the order of the file:

| # | Severity | Finding | Outcome |
|---|---|---|---|

Then, only what there is to say:

- Each rejected finding: one sentence and the reason.
- What you assumed where nothing said what should happen.
- Each test left out: the bug it was for, why, and how you checked the fix instead.
- What was not run or not verified. The fixes themselves were not reviewed: `/review-loop` does that.
- How many findings in the file are still open, and which ones wait for the user's decision from
  earlier runs.

Last, if there are any, the **deferred findings**, numbered as in the file, most severe first. The
user decides from this text alone, without opening the code, so for each one say in plain words:

- the severity, `file:line` and the defect, in one sentence;
- when it happens: the concrete case, and how likely it is;
- what it means if it stays: what goes wrong then, for whom, and whether anyone would notice;
- why you did not fix it: which of the two kinds it is. For the first, the simplest real fix that you
  found and what it would do to the code; for the second, the rule that would change and where it is
  written;
- the options: **a)** leave it as it is; **b)** fix it: what that takes, what it complicates or puts
  at risk, and what the application would do differently; **c)** simplify something (the code, the
  behaviour or the requirement) so that the case cannot happen or no longer matters, such as refusing
  the input with a clear error, and what is given up for it. If nothing can be simplified, say so;
- which option you recommend, and why.

End with the question: which option for each one (`3a, 7c` is enough as an answer). Fix none of them
before the answer.

## 5. What the user chose

1. Fix each finding with the option they chose, by the rules of step 2. The choice is made: do not
   defer it again. If the option turns out not to work as you described it, stop and say why.
2. Change its mark: fixed, with the option in words, or left as it is, decided by the user. The next
   agent must not take it up or ask about it again.
3. Report as in step 4, only what is new.
