#!/bin/sh
# Personal checks on every commit in the repositories where commit-guard.gitconfig is included.
# They live in the owner's global git configuration, so no repository and no colleague has them.
#
#   commit-guard.sh branch           refuses a commit on main, master, develop or release/*
#   commit-guard.sh message <file>   refuses a message over 140 characters or one that credits an
#                                    AI as author
#
# A refusal does not say how to skip the checks, so that an agent does not learn it from there.
# The guide (README.md) does. This file must keep LF line endings.

# Count characters, not bytes, whatever program started git.
LC_ALL=C.UTF-8
export LC_ALL

refuse() {
  echo "commit-guard: $1" >&2
  exit 1
}

check="$1"
[ $# -gt 0 ] && shift

case "$check" in
  branch)
    # A detached HEAD passes: rewriting a task branch commits on one.
    name="$(git symbolic-ref --quiet --short HEAD)"
    case "$name" in
      main | master | develop | release/*)
        refuse "no commits on '$name'. Switch to the task's branch." ;;
    esac
    ;;
  message)
    # Without git's comment lines and what follows its scissors line. "#123 Fix" is no comment.
    text="$(sed -E -e '/^# -+ >8 -+$/,$d' -e '/^#([[:space:]]|$)/d' "$1")"

    ai='copilot|anthropic|openai|cursoragent|gemini'
    if printf '%s\n' "$text" |
      grep -qiE "^[a-z-]+-by:.*($ai)|generated (with|by) .*(claude|chatgpt|codex|cursor|$ai)"; then
      refuse "the message credits an AI as author. Leave that line out."
    fi

    # Messages git writes by itself.
    case "$text" in
      'Merge '* | 'Revert "'* | 'fixup! '* | 'squash! '* | 'amend! '*) exit 0 ;;
    esac
    if [ "${#text}" -gt 140 ]; then
      refuse "the message has ${#text} characters; at most 140."
    fi
    ;;
  *)
    refuse "unknown check '$check'; see commit-guard.gitconfig."
    ;;
esac
exit 0
