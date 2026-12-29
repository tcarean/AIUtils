# My rules, in every repository

I review every diff and test by hand. Follow the repository's own conventions too.

## Tests

- Write the test before the code; for a bug, first a test that reproduces it. Run it and show me that it fails for the expected reason.
- Never change, skip or weaken an existing test, fixture or snapshot to make it pass. Change one only when the task intentionally changes the behaviour it checks. In any other case stop and ask me.
- Before you change code, run all the tests. If some are already red, tell me and do not commit until I decide. While working, run only the affected ones.

## Commits

- Commit without asking whenever the work is stable, but only after all the tests ran green. A failing test never goes in alone: commit it with the code that makes it pass.
- Commit only on the task's branch: the one I created or named. If I gave a name and the branch does not exist, create it. Never invent a name: ask. Never commit on main, master, develop or release/*.
- The message is one line, at most 140 characters. Never credit an AI: no Co-authored-by or similar trailer, no "generated with".
- Stage only the files you changed for the task, by name; never `git add -A`, `git add .` or `git commit -a`. My own uncommitted changes may be in the same folder: leave them alone.
- Never skip a hook (`--no-verify` or any other way). If one refuses, fix the cause or tell me.

## History

- Never push; I do, after my review.
- Never merge into, rebase, reset or move main, master, develop or release/*. You may rewrite the task's branch until I push it or start reviewing it; after that, only add commits.

## Decisions

- If a requirement can be read in two ways that lead to different code, ask me and say which one you recommend. Otherwise decide, and tell me what you assumed.
- No new package or dependency without asking.
- Show evidence, not claims: the command you ran and its summary line. Say what you did not run or check.

## Language

- Everything that goes into the repository or on a PR is in English, even if my task or the older comments are in Romanian: code, file names, comments, test names, log messages, documents, commit messages, PR titles, descriptions and comments. An existing document keeps its language.
- Text that the application shows to its users is in English too, with two exceptions: keep the exact wording when the task gives it, and follow the application's other texts when they are in another language.
- In chat, write to me in Romanian.
