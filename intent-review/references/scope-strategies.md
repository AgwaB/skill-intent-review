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

## Scope Quality Guidelines

The skill's core value — comparing intent against implementation — works best with focused, well-bounded changes. Broader scope dilutes intent precision and reduces review quality.

| Quality | Scope Type | Example | Why |
|---------|-----------|---------|-----|
| **Ideal** | Single PR or feature branch | `Branch vs main (7 commits)` — all for auth refactor | Clear intent, focused changes |
| **Ideal** | Last commit | `Last commit: fix token refresh` | Single purpose, easy to verify |
| **Good** | Last N commits (same feature) | `range HEAD~3..HEAD` — all auth-related | Bounded, cohesive intent |
| **Good** | Specific directory subset | "Only review src/auth" | Module-scoped intent |
| **Discouraged** | Entire repo with no change boundary | "Review everything" | No clear intent to align against |
| **Discouraged** | Multi-feature branch with unrelated changes | Branch touching auth, payments, UI, and docs | Multiple intents compete, findings lose context |

## Broad Scope Detection

After scope selection, evaluate whether the scope is too broad for effective intent alignment.

### Trigger Conditions (any one is sufficient)

1. **No git change boundary**: User requests review of "everything" or "the whole repo" without a diff range
2. **Multi-module spread**: Changed files span 3+ unrelated top-level modules
3. **Multi-intent signal**: Commit messages or file patterns suggest 2+ unrelated purposes

### Response Protocol

When broad scope is detected:

1. **Recommend narrowing** via AskUserQuestion — suggest specific alternatives:
   ```
   This scope covers N files across M modules (list modules).
   Narrower scope produces more precise intent alignment.

   Suggestions:
   - Review by module: src/auth (12 files), src/session (8 files)
   - Review last 3 commits only
   - Focus on a specific feature area

   Proceed with full scope or narrow down?
   ```

2. **If user proceeds with broad scope**:
   - Phase 1: require explicit primary intent confirmation ("What is the single most important goal?")
   - Secondary intents get lighter coverage (noted but not deeply reviewed)
   - Phase 3 metadata: add `Scope: Broad (user confirmed)`

3. **Never block**: Always allow the user to proceed — this is guidance, not enforcement
