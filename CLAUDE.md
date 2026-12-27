# AIUtils

Personal AI tools. `GithubCopilot-Skills/` holds four skills for GitHub Copilot in VS Code
(`/harta`, `/analiza`, `/planifica`, `/refresh-harta`), their zip and the guide, `README.md`.
`Notes/` holds a Git cheat sheet.

## Copilot skills: what was decided and why

These decisions date from 2026-12-27. The guide says how to use the skills and, in sections 2 and 3,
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
  rejected because in a submodule it returns a path inside the parent repo's `.git/modules`.
- **Refused access stops the skill.** Otherwise the model may treat the map as missing, or save it
  in the repo after all.
- **Approval prompts are the price of a folder outside the workspace.** Copilot asks separately for
  reading and for editing, and each time offers the file or a folder: the nearest parent Git
  repository or, without one, the file's folder
  ([VS Code docs](https://code.visualstudio.com/docs/agents/run/approvals)). The guide says to pick
  the folder, once per repo. Its label shows the repo's name but means the subfolder in `.arch/`.
  `git init` in `.arch/` would let two approvals cover every repo, but the owner does not want it.
- **Prompts give the absolute path of a plan, not `#file:`.** The docs offer **Add Context > Files**
  for files outside the workspace and do not say whether `#file:` reaches them. VS Code's Explorer
  does not show `.arch/` either, so `/harta` and `/planifica` end by giving the path.
- **Maps are in English, by the owner's choice.** That includes the section titles, the
  `[unverified]` marker and the header (`Verified at commit`, `Area`), which `/refresh-harta` reads.
  An existing map keeps its language when it is updated, so that it does not end up in two
  languages. The skills and the guide are in Romanian; plans have no set language.

## Changing the skills

- The "Folderul hărților" section is identical in all four skills: change it in all four. It is
  repeated because each skill loads on its own, and a shared file would cost another read.
- After any change to a skill, rebuild `copilot-skills.zip` from the four folders, as
  `skills/<name>/SKILL.md`. Copilot sees the change only after the folders are copied to
  `%USERPROFILE%\.copilot\skills\`, both on this computer (installed on 2026-12-27) and on the work
  computer.
- Test a change by having a subagent run the skill on a small throwaway repo, also from a worktree.
  Then check on disk that the files are in `.arch/<repo name>/` and that
  `git status --short --ignored` in the repo prints nothing.
- In Copilot, `%USERPROFILE%\.copilot\session-state\<id>\events.jsonl` shows what a run asked for:
  `permission.completed` events with `"decisionSource": "human_response"` are the prompts the owner
  saw.
- Tested on 2026-12-27. With Claude Sonnet subagents: `/harta`, `/planifica`, `/refresh-harta`. In
  Copilot (VS Code 1.151.1, model picked by Auto: MAI Code 2 Flash): `/harta` and `/refresh-harta`.
  Both wrote only in `.arch/`, and a saved read approval still held in the next session.
- Not tested: `/analiza`, `/planifica` in Copilot, an approval saved for the whole folder, and
  whether the organization's policy allows saved approvals.
- Known limit, left as it is: for an area map, `/refresh-harta` runs git only on the paths in the
  header, so a file moved elsewhere shows up as deleted and the skill does not say to look for it.
