#!/usr/bin/env bash
# Publication check: fails if a git repository would publish something internal to Kyros.
#
#   check.sh [DIR]                  the tracked tree of DIR (default: current directory)
#   check.sh --history [DIR]        also every commit: added lines, commit messages, file names
#   check.sh --private FILE [DIR]   also the private patterns in FILE (one extended regex per line)
#   check.sh --self-test            plants one case of every rule in a scratch repo and checks each fires
#
# Private patterns (client names, tax ids...) can never live in a public repository, this one
# included. They come from --private, from the file named by $PUBLICATION_CHECK_PRIVATE, or from the
# text of $PUBLICATION_CHECK_PRIVATE_PATTERNS (for CI secrets). Their findings never print the match.
#
# Per-repository configuration, optional, in DIR/.publication-check:
#   ignore-path <pathspec>   e.g. ignore-path tests/fixtures/**   (skipped by every rule)
#   ignore-line <regex>      a finding whose line matches is dropped
#   deny <regex>             an extra content rule for this repository
#
# Exit: 0 clean, 1 findings, 2 usage or environment error. Bash 3.2 compatible (macOS).
set -uo pipefail

history=0
private_file="${PUBLICATION_CHECK_PRIVATE:-}"
dir="."
self_test=0
while [ $# -gt 0 ]; do
  case "$1" in
    --history) history=1 ;;
    --private) shift; private_file="${1:?--private needs a file}" ;;
    --self-test) self_test=1 ;;
    -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "publication-check: unknown option $1" >&2; exit 2 ;;
    *) dir="$1" ;;
  esac
  shift
done

# Content rules: name and extended regex, applied to every tracked text file.
content_rules() {
  # A home directory with a real user name in it, with or without a slash after the name
  # ("/Users/alice" in a string is a home too). Placeholders are fine, and so is a URL path
  # (example.edu/home/x/): the directory cannot follow a letter or a digit.
  printf '%s\t%s\n' home-path '(^|[^A-Za-z0-9._-])/(Users|home)/[A-Za-z0-9._-]+([^A-Za-z0-9._-]|$)'
  # The same home as Claude Code encodes it in its project folders (~/.claude/projects/-Users-alice-dev).
  printf '%s\t%s\n' home-path '(^|[^A-Za-z0-9._-])-(Users|home)-[A-Za-z0-9._]+([-/"]|$)'
  # A reference to an item of the internal work tracker: T followed by 3-4 digits.
  printf '%s\t%s\n' tracker-ref '(^|[^A-Za-z0-9_])T[0-9]{3,4}(#[0-9]+)?([^A-Za-z0-9_]|$)'
  # The provenance marks of the internal documentation.
  printf '%s\t%s\n' provenance-mark '\[(medido|doctrina|hipotesis)\]'
  # A private key in a file.
  printf '%s\t%s\n' private-key '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----'
}
deny_rules() { # the deny lines of .publication-check, as content rules (BSD sed has no \t)
  config_lines deny | while IFS= read -r r; do [ -n "$r" ] && printf 'deny\t%s\n' "$r"; done
}
# Placeholders that the home-path rule lets through, and the shared folders that are nobody's home.
home_placeholder='[/-](Users|home)[/-](you|user|username|me|runner|example|Shared|linuxbrew|<[^>]*>|\$USER|\$\{USER\})([^A-Za-z0-9._]|$)'

# Path rules: name and extended regex, applied to the paths of tracked files.
path_rules() {
  printf '%s\t%s\n' internal-folder '(^|/)(diseno|\.claude/settings\.local\.json|CLAUDE\.local\.md)(/|$)'
  printf '%s\t%s\n' credential-file '(^|/)(\.env(\.[A-Za-z0-9_-]+)?|id_rsa|id_ecdsa|id_ed25519|credentials\.json|[^/]*\.(pem|key|p12|pfx|keychain))$'
}
# Paths the credential rule lets through.
path_allowed='(^|/)\.env\.(example|sample|template)$'

findings=0
annotate() { # rule, file, line, message
  findings=$((findings + 1))
  if [ "${GITHUB_ACTIONS:-}" = true ]; then
    if [ -n "$3" ]; then echo "::error file=$2,line=$3,title=publication-check $1::$4"
    else echo "::error title=publication-check $1::$2 $4"; fi
  fi
  printf '%-16s %s%s  %s\n' "$1" "$2" "${3:+:$3}" "$4"
}

trim() { # one line, at most 100 characters
  printf '%s' "$1" | tr -d '\r' | sed 's/^[[:space:]]*//' | cut -c1-100
}

config_lines() { # kind -> values from .publication-check
  [ -f .publication-check ] || return 0
  sed -n "s/^$1[[:space:]]\{1,\}//p" .publication-check | sed 's/[[:space:]]*$//'
}

pathspecs() { # the excludes of ignore-path, for git grep and git ls-files
  printf '%s\n' "."
  printf '%s\n' ":(exclude).publication-check"
  config_lines ignore-path | while IFS= read -r p; do [ -n "$p" ] && printf ':(exclude,glob)%s\n' "$p"; done
}

ignored_line() { # 0 if the line matches an ignore-line
  local text="$1" r
  while IFS= read -r r; do
    [ -n "$r" ] && printf '%s\n' "$text" | grep -qE -- "$r" && return 0
  done <<EOF
$(config_lines ignore-line)
EOF
  return 1
}

private_patterns() {
  if [ -n "$private_file" ]; then
    [ -f "$private_file" ] || { echo "publication-check: no private patterns file at $private_file" >&2; exit 2; }
    grep -vE '^[[:space:]]*(#|$)' "$private_file"
  fi
  if [ -n "${PUBLICATION_CHECK_PRIVATE_PATTERNS:-}" ]; then
    printf '%s\n' "$PUBLICATION_CHECK_PRIVATE_PATTERNS" | grep -vE '^[[:space:]]*(#|$)'
  fi
  return 0
}

check_tree() {
  local specs=() s rule rx file line text
  while IFS= read -r s; do specs+=("$s"); done <<EOF
$(pathspecs)
EOF
  # Content.
  { content_rules; deny_rules; } | while IFS="$(printf '\t')" read -r rule rx; do
    git grep -n -I -E -e "$rx" -- "${specs[@]}" 2>/dev/null | while IFS= read -r hit; do
      file="${hit%%:*}"; rest="${hit#*:}"; line="${rest%%:*}"; text="${rest#*:}"
      if [ "$rule" = home-path ] && ! printf '%s\n' "$text" | sed -E "s#$home_placeholder##g" | grep -qE -- "$rx"; then continue; fi
      ignored_line "$text" && continue
      echo "F	$rule	$file	$line	$(trim "$text")"
    done
  done
  private_patterns | while IFS= read -r rx; do
    git grep -n -I -i -E -e "$rx" -- "${specs[@]}" 2>/dev/null | while IFS= read -r hit; do
      file="${hit%%:*}"; rest="${hit#*:}"; line="${rest%%:*}"; text="${rest#*:}"
      # ignore-line applies here too, as it does in --history.
      ignored_line "$text" && continue
      echo "F	private	$file	$line	(match not shown)"
    done
  done
  # Paths.
  path_rules | while IFS="$(printf '\t')" read -r rule rx; do
    git ls-files -- "${specs[@]}" | grep -E -- "$rx" | grep -vE -- "$path_allowed" | while IFS= read -r file; do
      echo "F	$rule	$file	-	tracked file"
    done
  done
}

ignore_filter() { # drops the lines that match any ignore-line (cat when there are none)
  local rx
  rx="$(config_lines ignore-line | grep -v '^$' | paste -sd'|' -)"
  if [ -n "$rx" ]; then grep -vE -- "$rx"; else cat; fi
}

home_filter() { # for home-path: drops the placeholders and keeps the lines that still match
  sed -E "s#$home_placeholder##g" | grep -E -- "$1"
}

check_history() {
  local specs=() s rule rx n
  while IFS= read -r s; do specs+=("$s"); done <<LISTA
$(pathspecs)
LISTA
  # Added lines of every commit (minus ignore-path and ignore-line), and every commit message.
  { content_rules; deny_rules; } | while IFS="$(printf '\t')" read -r rule rx; do
    if [ "$rule" = home-path ]; then filtro=(home_filter "$rx"); else filtro=(cat); fi
    n=$(git log --all -p --no-color --format='%H' -U0 -- "${specs[@]}" | grep -E '^\+' | grep -vE '^\+\+\+ ' \
        | ignore_filter | grep -E -- "$rx" | "${filtro[@]}" | grep -c .)
    [ "$n" -gt 0 ] && echo "F	$rule	(history: added lines)	-	$n lines in past commits"
    n=$(git log --all --format='%B' | ignore_filter | grep -E -- "$rx" | "${filtro[@]}" | grep -c .)
    [ "$n" -gt 0 ] && echo "F	$rule	(history: commit messages)	-	$n lines"
  done
  private_patterns | while IFS= read -r rx; do
    n=$(git log --all -p --no-color --format='%B' -U0 -- "${specs[@]}" | grep -ciE -- "$rx")
    [ "$n" -gt 0 ] && echo "F	private	(history)	-	$n lines (match not shown)"
  done
  path_rules | while IFS="$(printf '\t')" read -r rule rx; do
    git log --all --format= --name-only -- "${specs[@]}" | sort -u | grep -E -- "$rx" | grep -vE -- "$path_allowed" | while IFS= read -r file; do
      echo "F	$rule	(history) $file	-	file existed in a past commit"
    done
  done
}

run() {
  cd "$dir" || { echo "publication-check: no directory $dir" >&2; exit 2; }
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "publication-check: $dir is not a git repository" >&2; exit 2; }
  local out
  out="$(check_tree; [ "$history" = 1 ] && check_history)"
  while IFS="$(printf '\t')" read -r tag rule file line text; do
    # A tab is whitespace for read: an empty field would vanish, so empty lines travel as "-".
    [ "$line" = - ] && line=""
    [ "$tag" = F ] && annotate "$rule" "$file" "$line" "$text"
  done <<EOF
$out
EOF
  if [ "$findings" -gt 0 ]; then
    echo "publication-check: $findings finding(s). Remove them, or explain the exception in .publication-check."
    return 1
  fi
  echo "publication-check: clean ($(git ls-files | wc -l | tr -d ' ') tracked files$([ "$history" = 1 ] && echo ", $(git rev-list --all | wc -l | tr -d ' ') commits"))"
  return 0
}

self_test() {
  # The positive control: every rule must fire on its planted case, and a clean repo must pass.
  local tmp tmp2 me fails=0 out
  me="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
  tmp="$(mktemp -d)"; SELF_TEST_TMP="$tmp"; trap '/bin/rm -rf "$SELF_TEST_TMP"' EXIT
  git -C "$tmp" init -q -b main && git -C "$tmp" config user.email t@example.com && git -C "$tmp" config user.name t
  printf 'see /Users/alice/dev/x\nfixed in T327#4\nit was [medido] today\nopen file:///home/bob/x\nstore in ~/.claude/projects/-Users-carol/x\nsecret: CLIENTE-SECRETO\nlet home = "/Users/dave"\n' > "$tmp/notes.md"
  printf '%s\n' '-----BEGIN OPENSSH PRIVATE KEY-----' > "$tmp/key.txt"
  printf 'x\n' > "$tmp/.env"; printf 'x\n' > "$tmp/server.pem"; printf 'x\n' > "$tmp/.env.example"
  mkdir -p "$tmp/diseno" "$tmp/fixtures"; printf 'x\n' > "$tmp/diseno/a.md"
  printf 'cd /Users/you/project and /home/runner/work\nT100 in a fixture\nsee https://example.edu/home/prof/notes\nflag --users-file and ~/.claude/projects/-Users-you-x\nhome("/Users/you") and /Users/Shared\ncliente-secreto, T100 in a fixture\n' > "$tmp/ok.md"
  printf 'T200\n' > "$tmp/fixtures/data.txt"
  printf 'ignore-path fixtures/**\nignore-line T100 in a fixture\ndeny FORBIDDEN-WORD\n' > "$tmp/.publication-check"
  printf 'FORBIDDEN-WORD\n' > "$tmp/deny.txt"
  # -f: a global gitignore usually hides .env and *.pem, and then the plant would test nothing.
  git -C "$tmp" add -A && git -C "$tmp" add -f .env server.pem && git -C "$tmp" commit -q -m "plant T999 in a message"
  out="$(PUBLICATION_CHECK_PRIVATE_PATTERNS='cliente-secreto' "$me" "$tmp" 2>&1)"
  expect() { if printf '%s\n' "$out" | grep -qE -- "$1"; then echo "ok    $2"; else echo "FAIL  $2"; fails=$((fails + 1)); fi; }
  refuse() { if printf '%s\n' "$out" | grep -qE -- "$1"; then echo "FAIL  $2"; fails=$((fails + 1)); else echo "ok    $2"; fi; }
  expect '^home-path +notes.md:1' 'home-path fires on a real user name'
  expect '^home-path +notes.md:4' 'home-path fires on file:///home/<name>/'
  expect '^home-path +notes.md:5' 'home-path fires on a Claude Code project folder (-Users-<name>)'
  expect '^home-path +notes.md:7' 'home-path fires on a home with no slash after the name'
  expect '^tracker-ref +notes.md:2' 'tracker-ref fires'
  expect '^provenance-mark +notes.md:3' 'provenance-mark fires'
  expect '^private +notes.md:6 +\(match not shown\)' 'private pattern fires, case-insensitive, without printing it'
  refuse 'CLIENTE-SECRETO' 'the private match is never printed'
  expect '^private-key +key.txt:1' 'private-key fires'
  expect '^credential-file +\.env ' 'credential-file fires on .env'
  expect '^credential-file +server.pem ' 'credential-file fires on *.pem'
  refuse 'env\.example' '.env.example is allowed'
  expect '^internal-folder +diseno/a.md' 'internal-folder fires'
  expect '^deny +deny.txt:1' 'deny from .publication-check fires'
  refuse 'ok\.md' 'placeholders, URL paths and ignore-line (private patterns too) are let through'
  refuse 'fixtures/' 'ignore-path is skipped'
  expect '[0-9]+ finding' 'exits with findings'
  out="$("$me" --history "$tmp" 2>&1)"
  expect '^tracker-ref +\(history: commit messages\)' '--history reads commit messages'
  # A repository with nothing but allowed things: its history must be clean.
  tmp2="$(mktemp -d)"; SELF_TEST_TMP2="$tmp2"; trap '/bin/rm -rf "$SELF_TEST_TMP" "$SELF_TEST_TMP2"' EXIT
  git -C "$tmp2" init -q -b main && git -C "$tmp2" config user.email t@example.com && git -C "$tmp2" config user.name t
  mkdir -p "$tmp2/fixtures"; printf 'T200\n' > "$tmp2/fixtures/data.txt"
  printf 'cd /Users/you/x\nsee https://example.edu/home/prof/notes\nT100 in a fixture\n' > "$tmp2/ok.md"
  printf 'ignore-path fixtures/**\nignore-line T100 in a fixture\n' > "$tmp2/.publication-check"
  git -C "$tmp2" add -A && git -C "$tmp2" commit -q -m "only allowed things"
  if "$me" --history "$tmp2" >/dev/null 2>&1; then echo "ok    --history keeps placeholders, URL paths, ignore-path and ignore-line"
  else echo "FAIL  --history keeps placeholders, URL paths, ignore-path and ignore-line"; fails=$((fails + 1)); fi
  git -C "$tmp" rm -q -r --cached . && /bin/rm -rf "${tmp:?}"/* "${tmp:?}"/.env* "${tmp:?}/.publication-check"
  printf 'nothing to see\n' > "$tmp/README.md"; git -C "$tmp" add -A && git -C "$tmp" commit -q -m "clean"
  if "$me" "$tmp" >/dev/null 2>&1; then echo "ok    a clean tree passes"; else echo "FAIL  a clean tree passes"; fails=$((fails + 1)); fi
  out="$("$me" --history "$tmp" 2>&1)"
  expect '\(history\) diseno/a.md' '--history finds a file that only exists in the past'
  [ "$fails" = 0 ] && { echo "self-test: all rules fire"; return 0; }
  echo "self-test: $fails failure(s)"; return 1
}

if [ "$self_test" = 1 ]; then self_test; exit $?; fi
run; exit $?
