# Intent Collection Sources &amp; Priority Cascade

Referenced by SKILL.md Phase 1.

## Priority Cascade

Try in order, stop when sufficient intent is gathered:

| Priority | Source | Location | Parsing Method | Confidence |
|----------|--------|----------|---------------|------------|
| 1 | Direct developer input | AskUserQuestion response | Verbatim | Highest |
| 2 | Plan files | `docs/plans/*.md`, `.claude/plans/*.md`, `.omc/notepads/*/` | Extract goals, requirements, acceptance criteria sections | High |
| 3 | PR description | `gh pr view --json body` | Parse structured sections (## What, ## Why, ## How) | High |
| 4 | Commit messages | Aggregate messages in scope range | Extract intent verbs and objects | Medium |
| 5 | Requirements docs | `REQUIREMENTS.md`, `specs/`, `docs/requirements/` | Match changed files to relevant requirement sections | Medium |
| 6 | Codebase inference | Test names, docstrings, module structure, type signatures | Infer behavioral intent from naming and structure | Low |

## Important Rules

- **Priority 1-5 ONLY in Phase 1 Step A** (before reading implementation code)
- **Priority 6 ONLY in Phase 1 Step B** (after intent is confirmed, only if Priorities 1-5 yielded nothing)
- Using Priority 6 before confirming intent creates circular reasoning

## Direct Mode Relationship

When **Direct mode** is active (user chose to describe intent directly):
- **Priority 1** = user's stated intent (the direct description they provide)
- **Priority 2-5** are used for **cross-check only**, not for building the initial Intent Model
- The skill reads all changed files and compares against the stated intent
- Mismatches trigger follow-up questions (partial match, conflict, scope mismatch, too vague)
- If information remains insufficient after multiple attempts, offer fallback to **Assisted mode**

When **Assisted mode** is active (default):
- Priority 1-5 sources are gathered in order as usual
- Priority 1 (direct developer input) comes from AskUserQuestion confirmation responses

## Dual-Lens Analysis

After gathering from sources, construct two views:

### Intent Hat (Phase 1 Step A)
"The developer intended to [goal], affecting [scope], with [constraints]"

Build from Priority 1-5 sources only.

### Code Hat (Phase 1 Step B)
"The code actually [does X], touching [files], with [observable behaviors]"

Build after reading changed files and their context.

### Delta
The difference between Intent Hat and Code Hat drives Phase 2 review questions.

## Relevant Question Bank Subset

From the full 13-question bank, only these 5 are relevant for intent verification:

| # | Category | Question |
|---|----------|----------|
| 1 | Goal | "What is the main goal of these changes?" |
| 2 | Scope | "What is in scope? What is explicitly out of scope?" |
| 3 | Flow | "What is the main user/data flow being changed?" |
| 4 | Edge cases | "What edge cases did you consider?" |
| 5 | Done criteria | "What does 'done' look like for this change?" |

## Conflicting Intent Sources

When multiple sources provide conflicting intent:
1. Present the conflict to the developer via AskUserQuestion
2. Ask them to resolve which source is canonical
3. Use their response as the definitive intent
4. Note in the Intent Model which sources were used and which were overridden

## Low-Confidence Intent (Priority 6 Only)

When Priority 1-5 sources yield no intent and Priority 6 is the sole source:
- Mark the Intent Model with `Confidence: Low (inferred from code)`
- Note this prominently in INTENT_REVIEW.md metadata
- Ask follow-up questions until ambiguity is resolved (no question limit in Phase 1)
