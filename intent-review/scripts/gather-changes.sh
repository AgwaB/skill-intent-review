#!/usr/bin/env bash
set -euo pipefail

# gather-changes.sh — git state analysis and change extraction helper
# Usage:
#   gather-changes.sh info
#   gather-changes.sh diff staged|working|commit <sha>|range <base>..<head>|branch [name]|pr <num>

# ---------------------------------------------------------------------------
# Lockfile / generated-file / binary exclusion patterns (applied to diff, not FILES)
# These are matched against the filename extracted from "diff --git a/... b/..." lines.
# ---------------------------------------------------------------------------

# AWK regex matching filenames that should be excluded from the diff body.
# Covers: lockfiles, minified assets, sourcemaps, and common binary formats.
DIFF_EXCLUDE_AWK_REGEX='package-lock\.json$|yarn\.lock$|pnpm-lock\.yaml$|-lock\.json$|\.lock$|\.min\.js$|\.min\.css$|\.map$|\.png$|\.jpe?g$|\.gif$|\.ico$|\.webp$|\.bmp$|\.tiff?$|\.pdf$|\.zip$|\.tar$|\.gz$|\.br$|\.wasm$|\.ttf$|\.otf$|\.woff2?$|\.eot$|\.mp4$|\.mp3$|\.mov$|\.avi$|\.bin$|\.exe$|\.so$|\.dylib$|\.dll$'

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

check_git_repo() {
  if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "Error: not a git repository" >&2
    exit 1
  fi
}

# Detect base branch for a given ref (HEAD if empty).
# Outputs two lines:
#   BASE_BRANCH=<name>
#   COMMITS_AHEAD=<n>
# On failure: outputs BASE_BRANCH=unknown / COMMITS_AHEAD=0 and warns to stderr.
detect_base_branch() {
  local ref="${1:-HEAD}"

  local base=""

  # 1. Try main
  if git merge-base "$ref" main > /dev/null 2>&1; then
    base="main"
  # 2. Try master
  elif git merge-base "$ref" master > /dev/null 2>&1; then
    base="master"
  # 3. Try upstream tracking branch
  elif upstream=$(git rev-parse --abbrev-ref "@{upstream}" 2>/dev/null); then
    base="$upstream"
  else
    echo "Warning: could not determine base branch; falling back to unknown" >&2
    printf 'BASE_BRANCH=unknown\nCOMMITS_AHEAD=0\n'
    return
  fi

  local merge_base commits_ahead=0
  if merge_base=$(git merge-base "$ref" "$base" 2>/dev/null); then
    commits_ahead=$(git rev-list --count "${merge_base}..${ref}" 2>/dev/null || echo 0)
  fi

  printf 'BASE_BRANCH=%s\nCOMMITS_AHEAD=%s\n' "$base" "$commits_ahead"
}

# filter_diff: pipe git diff output through awk to remove binary sections and
# excluded file sections (lockfiles, minified assets, binary formats).
# Reads from stdin, writes filtered diff to stdout.
# Uses LC_ALL=C throughout to handle raw binary bytes without encoding errors.
filter_diff() {
  local exclude_regex="$1"
  LC_ALL=C awk -v exclude_regex="$exclude_regex" '
    /^diff --git / {
      # Flush buffered header if the previous section was not suppressed
      if (length(pending) > 0 && in_skip == 0 && in_binary == 0) {
        print pending
      }
      in_binary = 0
      # Extract filename from "diff --git a/foo b/foo"
      fname = $0
      sub(/^diff --git a\/.* b\//, "", fname)
      if (fname ~ exclude_regex) {
        in_skip = 1
      } else {
        in_skip = 0
      }
      pending = $0
      next
    }
    /^Binary files/ {
      in_binary = 1
      pending = ""
      next
    }
    {
      if (in_binary == 0 && in_skip == 0) {
        if (length(pending) > 0) { print pending; pending = "" }
        print
      } else {
        pending = ""
      }
    }
    END {
      if (length(pending) > 0 && in_skip == 0 && in_binary == 0) { print pending }
    }
  '
}

# Print the three-section diff output.
# Args: all arguments are forwarded directly to git diff as the diff specifier
#       (e.g. --cached, HEAD, sha^..sha, merge_base..ref).
print_diff_output() {
  local -a diff_spec=("$@")

  # DIFFSTAT: all files (git handles stat display cleanly)
  echo "=== DIFFSTAT ==="
  LC_ALL=C git diff --stat "${diff_spec[@]}" 2>/dev/null || true

  # FILES: ALL changed files including filtered ones
  echo "=== FILES ==="
  LC_ALL=C git diff --name-only "${diff_spec[@]}" 2>/dev/null || true

  # DIFF: filtered via awk (no binary content, no lockfiles/minified/images)
  echo "=== DIFF ==="
  local diff_output
  diff_output=$(LC_ALL=C git diff "${diff_spec[@]}" 2>/dev/null | filter_diff "$DIFF_EXCLUDE_AWK_REGEX" || true)

  local line_count
  line_count=$(printf '%s\n' "$diff_output" | wc -l | tr -d ' ')

  if [[ "$line_count" -gt 500 ]]; then
    echo "# WARNING: Large diff (${line_count} lines). Consider reviewing a file subset."
  fi

  printf '%s\n' "$diff_output"
}

# ---------------------------------------------------------------------------
# info mode
# ---------------------------------------------------------------------------

mode_info() {
  check_git_repo

  local staged_count unstaged_count branch last_commit_msg

  staged_count=$(git diff --cached --name-only 2>/dev/null | wc -l | tr -d ' ')
  unstaged_count=$(git diff --name-only 2>/dev/null | wc -l | tr -d ' ')
  branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
  last_commit_msg=$(git log -1 --format="%s" 2>/dev/null || echo "")

  echo "STAGED_COUNT=${staged_count}"
  echo "UNSTAGED_COUNT=${unstaged_count}"
  echo "BRANCH=${branch}"

  # Base branch + commits ahead (detect_base_branch prints the two lines)
  detect_base_branch "HEAD"

  echo "LAST_COMMIT_MSG=${last_commit_msg}"

  # gh availability and PR info
  if ! command -v gh > /dev/null 2>&1; then
    echo "GH_AVAILABLE=false"
    return
  fi

  local pr_json
  if pr_json=$(gh pr view --json number,title 2>/dev/null); then
    echo "GH_AVAILABLE=true"
    local pr_number pr_title
    pr_number=$(printf '%s\n' "$pr_json" | grep -o '"number":[0-9]*' | grep -o '[0-9]*' || true)
    pr_title=$(printf '%s\n' "$pr_json" \
      | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('title',''))" 2>/dev/null \
      || true)
    if [[ -n "${pr_number:-}" ]]; then
      echo "PR_NUMBER=${pr_number}"
    fi
    if [[ -n "${pr_title:-}" ]]; then
      echo "PR_TITLE=${pr_title}"
    fi
  else
    # gh is present but pr view failed (no PR, or not a gh-backed repo, etc.)
    echo "GH_AVAILABLE=false"
  fi
}

# ---------------------------------------------------------------------------
# diff mode
# ---------------------------------------------------------------------------

mode_diff() {
  check_git_repo

  local scope="${1:-}"
  if [[ -z "$scope" ]]; then
    echo "Error: 'diff' mode requires a scope argument" >&2
    echo "Usage: gather-changes.sh diff staged|working|commit <sha>|range <base>..<head>|branch [name]|pr <num>" >&2
    exit 1
  fi
  shift

  case "$scope" in
    staged)
      print_diff_output --cached
      ;;

    working)
      print_diff_output HEAD
      ;;

    commit)
      local sha="${1:-}"
      if [[ -z "$sha" ]]; then
        echo "Error: 'commit' scope requires a <sha> argument" >&2
        exit 1
      fi
      print_diff_output "${sha}^..${sha}"
      ;;

    range)
      local range_spec="${1:-}"
      if [[ -z "$range_spec" ]]; then
        echo "Error: 'range' scope requires a <base>..<head> argument" >&2
        exit 1
      fi
      print_diff_output "${range_spec}"
      ;;

    branch)
      local branch_name="${1:-}"
      local ref="${branch_name:-HEAD}"

      # detect_base_branch outputs BASE_BRANCH=x\nCOMMITS_AHEAD=n
      local base_info
      base_info=$(detect_base_branch "$ref")
      local base_branch
      base_branch=$(printf '%s\n' "$base_info" | grep '^BASE_BRANCH=' | cut -d= -f2)

      if [[ "$base_branch" == "unknown" ]]; then
        echo "Error: could not determine base branch for diff" >&2
        exit 1
      fi

      local merge_base
      if ! merge_base=$(git merge-base "$ref" "$base_branch" 2>/dev/null); then
        echo "Error: could not find common ancestor between '${ref}' and '${base_branch}'" >&2
        exit 1
      fi

      print_diff_output "${merge_base}..${ref}"
      ;;

    pr)
      local pr_num="${1:-}"
      if [[ -z "$pr_num" ]]; then
        echo "Error: 'pr' scope requires a <num> argument" >&2
        exit 1
      fi

      if ! command -v gh > /dev/null 2>&1; then
        echo "gh CLI unavailable or failed. Please select a different scope." >&2
        exit 2
      fi

      local raw_diff
      if ! raw_diff=$(gh pr diff "$pr_num" 2>/dev/null); then
        echo "gh CLI unavailable or failed. Please select a different scope." >&2
        exit 2
      fi

      # DIFFSTAT: apply stat to binary-free, lockfile-free version
      echo "=== DIFFSTAT ==="
      local tmpfile
      tmpfile=$(mktemp /tmp/gather-changes-pr.XXXXXX)
      printf '%s\n' "$raw_diff" > "$tmpfile"
      git apply --stat "$tmpfile" 2>/dev/null || true
      rm -f "$tmpfile"

      # FILES: ALL changed files from the raw diff (including filtered ones)
      echo "=== FILES ==="
      printf '%s\n' "$raw_diff" \
        | grep '^diff --git ' \
        | sed 's|diff --git a/.* b/||' \
        || true

      # DIFF: filter binary files and lockfile hunks
      echo "=== DIFF ==="
      local filtered_diff
      filtered_diff=$(printf '%s\n' "$raw_diff" | awk '
        /^diff --git / {
          in_skip = 0
          # skip binary indicator lines that follow
        }
        /^Binary files/ { in_skip = 1 }
        /^diff --git .*(-lock\.json|\.lock |package-lock\.json|yarn\.lock|pnpm-lock\.yaml|\.min\.js|\.min\.css|\.map )/ {
          in_skip = 1
        }
        !in_skip { print }
      ')

      local line_count
      line_count=$(printf '%s\n' "$filtered_diff" | wc -l | tr -d ' ')

      if [[ "$line_count" -gt 500 ]]; then
        echo "# WARNING: Large diff (${line_count} lines). Consider reviewing a file subset."
      fi

      printf '%s\n' "$filtered_diff"
      ;;

    *)
      echo "Error: unknown scope '${scope}'" >&2
      echo "Usage: gather-changes.sh diff staged|working|commit <sha>|range <base>..<head>|branch [name]|pr <num>" >&2
      exit 1
      ;;
  esac
}

# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------

usage() {
  cat >&2 <<'EOF'
Usage:
  gather-changes.sh info
  gather-changes.sh diff staged
  gather-changes.sh diff working
  gather-changes.sh diff commit <sha>
  gather-changes.sh diff range <base>..<head>
  gather-changes.sh diff branch [name]
  gather-changes.sh diff pr <num>
EOF
  exit 1
}

MODE="${1:-}"
shift || true

case "$MODE" in
  info)
    mode_info
    ;;
  diff)
    mode_diff "$@"
    ;;
  "")
    usage
    ;;
  *)
    echo "Error: unknown mode '${MODE}'" >&2
    usage
    ;;
esac
