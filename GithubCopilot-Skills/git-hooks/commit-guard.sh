#!/bin/sh
# Personal checks on every commit in the repositories where commit-guard.gitconfig is included.
# They live in the owner's global git configuration, so no repository and no colleague has them.
#
#   commit-guard.sh branch           refuses a commit on main, master, develop or release/*
#   commit-guard.sh build            refuses a commit when the solution does not build
#   commit-guard.sh message <file>   refuses a message over 140 characters or one that credits an
#                                    AI as author
#
# Git reads only the exit code: 0 lets the commit go on, anything else stops it.
# A refusal does not say how to skip the checks, so that an agent does not learn it from there.
# The guide (README.md) does. This file must keep LF line endings.

# --- Setup, shared by the three checks -----------------------------------------------------------

# Count characters, not bytes, whatever program started git.
LC_ALL=C.UTF-8
export LC_ALL

# Stops the commit: prints the reason where git shows it and ends with an error code.
refuse() {
  echo "commit-guard: $1" >&2
  exit 1
}

# Tells whether the current branch is one that nobody commits on directly.
# A detached HEAD is not protected: rewriting a task branch commits on one.
branch="$(git symbolic-ref --quiet --short HEAD)"
on_protected_branch() {
  case "$branch" in
    main | master | develop | release/*) return 0 ;;
  esac
  return 1
}

# The first argument, from commit-guard.gitconfig, names the check. What is left are the arguments
# git adds itself: for a message, the file that holds it.
check="$1"
[ $# -gt 0 ] && shift

case "$check" in

  # --- guard-branch: no commits on a protected branch --------------------------------------------
  branch)
    if on_protected_branch; then
      refuse "no commits on '$branch'. Switch to the task's branch."
    fi
    ;;

  # --- guard-build: the solution must build ------------------------------------------------------
  build)
    # 1. Skip the build when the commit is refused anyway. Git runs this check even after
    #    guard-branch has refused, unless guard-branch is switched off.
    if on_protected_branch &&
      [ "$(git config --type=bool --default true hook.guard-branch.enabled)" = true ]; then
      exit 0
    fi

    # 2. Read the path of the solution from the git configuration, with / instead of \.
    solution="$(git config commit-guard.solution | tr '\\' /)"
    [ -n "$solution" ] || refuse "commit-guard.solution is not set; see commit-guard.gitconfig."

    # 3. Note which repository the commit is in, then clear the variables through which git names it.
    #    Neither the git command below, about the solution's folder, nor the build may take it from
    #    there.
    repo="$(git rev-parse --path-format=absolute --git-common-dir)"
    unset $(git rev-parse --local-env-vars)

    # 4. Find the repository that holds the solution, and compare the two.
    folder="$(dirname "$solution")"
    owner="$(git -C "$folder" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
    if [ "$owner" -ef "$repo" ]; then
      # The same one. Make the path relative to the root, where hooks run, so that a worktree builds
      # its own files and not those of the main checkout, which an absolute path names.
      solution="$(git -C "$folder" rev-parse --show-prefix)$(basename "$solution")"
    elif [ -n "$owner" ]; then
      # Another one: its build says nothing about this commit, so let the commit go on.
      echo "commit-guard: build not checked, '$solution' is in another repository." >&2
      exit 0
    fi
    # In no repository at all, for example in the folder above them: build it as it is.

    # 5. A missing file stops the commit, so that a wrong path does not pass for a green build.
    [ -f "$solution" ] || refuse "solution '$solution' not found; see commit-guard.solution."

    # 6. Build, with the output in a temporary file that is deleted at the end.
    echo "commit-guard: building '$solution'..." >&2
    log="$(mktemp)"
    trap 'rm -f "$log"' EXIT
    if ! dotnet build "$solution" --nologo -v q -clp:ErrorsOnly </dev/null >"$log" 2>&1; then
      # Show only the errors, each once; an agent pays for every line. Without any, for example when
      # dotnet is missing, show the end of the output.
      errors="$(grep ': error ' "$log" | sort -u | head -n 20)"
      printf '%s\n' "${errors:-$(tail -n 20 "$log")}" >&2
      refuse "the build is red. Make it green, then commit."
    fi
    ;;

  # --- guard-message: a short message, with no AI as author --------------------------------------
  message)
    # 1. Read the message without git's comment lines and what follows its scissors line.
    #    "#123 Fix" is no comment.
    text="$(sed -E -e '/^# -+ >8 -+$/,$d' -e '/^#([[:space:]]|$)/d' "$1")"

    # 2. Refuse a line such as "Co-authored-by: Copilot" or "Generated with Claude".
    ai='copilot|anthropic|openai|cursoragent|gemini'
    if printf '%s\n' "$text" |
      grep -qiE "^[a-z-]+-by:.*($ai)|generated (with|by) .*(claude|chatgpt|codex|cursor|$ai)"; then
      refuse "the message credits an AI as author. Leave that line out."
    fi

    # 3. Messages that git writes by itself may be of any length.
    case "$text" in
      'Merge '* | 'Revert "'* | 'fixup! '* | 'squash! '* | 'amend! '*) exit 0 ;;
    esac

    # 4. Refuse any other message over 140 characters.
    if [ "${#text}" -gt 140 ]; then
      refuse "the message has ${#text} characters; at most 140."
    fi
    ;;

  # --- A wrong name in commit-guard.gitconfig: stop, so that a check is not lost unnoticed --------
  *)
    refuse "unknown check '$check'; see commit-guard.gitconfig."
    ;;
esac

# Nothing was refused: the commit goes on.
exit 0
