# Scope Detection &amp; Smart Option Construction

Referenced by SKILL.md Phase 0.

## Git State Analysis

Parse `gather-changes.sh info` output. Each line is `KEY=value`. Missing keys mean the feature is unavailable (e.g., no `PR_NUMBER` = no PR option). `GH_AVAILABLE=false` means skip all `gh`-dependent options.

## Dynamic Option Construction Rules

Present exactly N options based on detected state. Options are concise — just the label, no explanation.

| Condition | Option Added |
|-----------|-------------|
| Staged files exist | `Staged changes (N files)` |
| Unstaged modifications exist | `Working tree changes (N files)` |
| On feature branch with commits ahead | `Branch vs <base> (N commits)` |
| Open PR detected (GH_AVAILABLE=true only) | `PR #<num>: <title>` |
| Always | `Last commit: <message>` |
| Always | `Custom commit range...` |

### Example

```
What should I review?

1. Staged changes (3 files)
2. Working tree changes (5 files)
3. Branch vs main (7 commits)
4. PR #42: Add auth flow
5. Last commit: fix token refresh
6. Custom commit range...
```

## Scope-to-Command Mapping

| User Selection | gather-changes.sh Command |
|----------------|---------------------------|
| Staged changes | `gather-changes.sh diff staged` |
| Working tree changes | `gather-changes.sh diff working` |
| Branch vs <base> | `gather-changes.sh diff branch` |
| PR #<num> | `gather-changes.sh diff pr <num>` |
| Last commit | `gather-changes.sh diff commit HEAD` |
| Custom commit range | Ask user for range, then `gather-changes.sh diff range <input>` |

## Large Diff Handling

When total diff exceeds 500 lines, after scope selection, present a follow-up option:

```
The diff is large (N lines across M files). How would you like to proceed?

1. Review all files
2. Select a subset (sorted by change size)
```

If user selects subset, show files sorted by lines changed (most first) and let user pick which to review.
