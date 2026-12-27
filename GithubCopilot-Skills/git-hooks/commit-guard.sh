#!/bin/sh
# Personal checks on every commit in the repositories where commit-guard.gitconfig is included.
# They live in the owner's global git configuration, so no repository and no colleague has them.
#
#   commit-guard.sh branch           refuses a commit on main, master, develop or release/*
#   commit-guard.sh secrets          refuses a commit that adds a password or a key
#   commit-guard.sh build            refuses a commit when the solution does not build
#   commit-guard.sh message <file>   refuses a message over 140 characters or one that credits an
#                                    AI as author
#
# Git reads only the exit code: 0 lets the commit go on, anything else stops it.
# A refusal neither says how to skip the checks nor names commit-guard.gitconfig, where the way is
# written, so that an agent does not learn it from there. The guide (README.md) says how.
# This file must keep LF line endings.

# --- Setup, shared by the four checks ------------------------------------------------------------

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
# The name is compared in lower case: on Windows "git switch MAIN" checks out main under that name.
branch="$(git symbolic-ref --quiet --short HEAD)"
branch_lower="$(printf '%s' "$branch" | tr '[:upper:]' '[:lower:]')"
on_protected_branch() {
  case "$branch_lower" in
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

  # --- guard-secrets: no passwords and no keys ---------------------------------------------------
  secrets)
    # The owner's own commit, by hand, is only warned about what would stop another one.
    stop() {
      [ "$(git config commit-guard.secrets)" = warn ] || refuse "$1"
      echo "commit-guard: $1 (Committed all the same.)" >&2
      exit 0
    }

    # 1. Read the pattern of the /secrete skill, so that both look for the same things. Without it
    #    nothing can be checked, so the commit stops.
    patterns="${USERPROFILE:-$HOME}/.copilot/skills/secrete/tipare.txt"
    [ -f "$patterns" ] || stop "'$patterns' not found; it comes with the /secrete skill."
    pattern="$(awk '!/^#/ { sub(/\r$/, ""); printf "%s", $0 }' "$patterns")"

    # 2. The endings of a name that is not the name of a secret itself.
    other='url|uri|endpoint|path|file|header|name|field|type|id|length|lifetime|expir[a-z]*|issuer'
    other="$other|audience|scope|provider|scheme|method|mode|policy|ref|label|text|title|message|format"
    other="$other|version|size|count|limit|ttl|timeout|minutes|seconds|hours|days|askpass"

    # 3. A way to list the staged lines that add a secret, compared with commit $1 or, without it,
    #    with HEAD: the file, the line and the name of the secret. The value is never printed: the
    #    pattern has it in a look-ahead, which grep -o leaves out. It is not written to a file either.
    list_secrets() {
      git diff --cached --no-color --no-ext-diff --no-relative --default-prefix --unified=0 \
        ${1:+"$1"} |
        LC_ALL=C awk '
          # Inside a hunk: put the file and the number before each added line.
          added > 0 && /^\+/ { print "\001" file ":" line++ "\002" substr($0, 2); added--; next }
          deleted > 0 && /^-/ { deleted--; next }
          # Between hunks: note the file, then the line where the hunk starts and its size.
          /^\+\+\+ / { file = $0; gsub(/^\+\+\+ "?(b\/)?|"?\t?$/, "", file); next }
          /^@@ / {
            split($2, old, ","); deleted = (2 in old) ? old[2] : 1
            split($3, new, ","); added = (2 in new) ? new[2] : 1
            line = substr(new[1], 2)
          }
          # A binary file made to hold keys.
          /^Binary files .*\.(pfx|p12|jks|keystore|kdbx)"? differ$/ {
            sub(/^Binary files .* and "?(b\/)?/, ""); sub(/"? differ$/, "")
            print "\003" $0 ": a file that holds keys"
          }
          # A made-up line, last: if it does not come out below, the search did not work.
          END { print "\001control\002Password=%CONTROL%" }' |
        LC_ALL=C grep -aoiP "^\x01[^\x02]*\x02|^\x03.*|$pattern" |
        LC_ALL=C awk -v other="$other" '
          /^\001/ { place = substr($0, 2, length($0) - 2); next }
          /^\003/ { print "  " substr($0, 2); next }
          place == "control" { worked = 1; next }
          # Leave out generated files, whose code looks like "token=...". /secrete still lists them.
          place ~ /\.(min\.js|map):[0-9]+$/ { next }
          # Leave out a value that the pattern shows because it is harmless: a variable, "changeme".
          /[=:>(,].*([[:alnum:]_}%)*.!#-]|<[^<>]*>)$/ { next }
          # Leave out a name that says the value is something else, such as TokenUrl or max_tokens.
          tolower($0) ~ "^[^=:>(,]*(" other ")s?[^[:alnum:]=:>(,]*(value)?[=:>(,]" { next }
          /^(max|min|num|total|used|input|output|prompt|completion)[A-Za-z_ -]*tokens/ { next }
          { print "  " place ": " $0 }
          END { exit !worked }'
    }

    # 4. List them. In a merge, keep only the lines that are new for the other side too: the rest
    #    are the work of others, already committed.
    broken="the search for secrets did not work, so nothing was checked."
    found="$(list_secrets)" || stop "$broken"
    if [ -n "$found" ] && git rev-parse --quiet --verify MERGE_HEAD >/dev/null; then
      theirs="$(list_secrets MERGE_HEAD)" || stop "$broken"
      found="$(printf '%s\n' "$found" | grep -Fx -e "$theirs")"
    fi

    # 5. Say what to do with each kind of value, so that an agent does not look for a way around.
    if [ -n "$found" ]; then
      echo "commit-guard: this looks like a password or a key:" >&2
      printf '%s\n' "$found" | head -n 20 >&2
      echo "commit-guard: made up for a test? Use a value that shows it, such as \"fake-token\"." >&2
      stop "real? Take it out and read it from the environment or from user secrets."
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
    [ -n "$solution" ] || refuse "commit-guard.solution, the path of the solution, is not set."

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
    # 1. Read the message without what follows git's scissors line: the diff that "commit -v" adds.
    raw="$(sed -E '/^# -+ >8 -+$/,$d' "$1")"

    # 2. Refuse a line such as "Co-authored-by: Copilot" or "Generated with Claude", also behind a
    #    "#": git keeps that line when the message comes from -m. "cursor" counts only in a trailer,
    #    because "generated with cursor" may be about a database.
    ai='copilot|claude|anthropic|chatgpt|gpt|openai|codex|gemini'
    trailer="^(#[[:space:]]*)?[a-z-]+-by:.*\b($ai|cursor)\b"
    phrase="generated (with|by) .*\b($ai)\b"
    if printf '%s\n' "$raw" | grep -qiE "$trailer|$phrase"; then
      refuse "the message credits an AI as author. Leave that line out."
    fi

    # 3. Leave out git's comment lines, which only a message from the editor has, so that they do
    #    not count for the length. "#123 Fix" is no comment.
    text="$(printf '%s\n' "$raw" | sed -E '/^#([[:space:]]|$)/d')"

    # 4. Messages that git writes by itself may be of any length.
    case "$text" in
      'Merge '* | 'Revert "'* | 'fixup! '* | 'squash! '* | 'amend! '*) exit 0 ;;
    esac

    # 5. Refuse any other message over 140 characters.
    if [ "${#text}" -gt 140 ]; then
      refuse "the message has ${#text} characters; at most 140."
    fi
    ;;

  # --- A wrong name in commit-guard.gitconfig: stop, so that a check is not lost unnoticed --------
  *)
    refuse "unknown check '$check' in the command of a hook."
    ;;
esac

# Nothing was refused: the commit goes on.
exit 0
