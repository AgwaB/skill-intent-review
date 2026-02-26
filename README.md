# intent-review

Code review that judges implementation against confirmed intent, not in isolation.

Traditional code review happens after the fact: does this code work? Intent Review happens first: did you build what you meant to? It captures the developer's design intent through interactive dialogue, then evaluates every code change against that confirmed intent. This catches forgotten features (GAPs), unintentional deviations (DIVERGED), unrequested additions (EXCESS), and security issues contextualized by what the code was supposed to do.

## How It Works

Intent Review runs three phases. **Phase 0** sets up the review by asking what you want reviewed and how you want to describe your intent. **Phase 1** gathers and confirms your design intent through guided questions or direct description, then reads the actual code to build a model of what was implemented. **Phase 2** reviews every line of code against that confirmed intent, classifying each change and surfacing mismatches. Output is always an `INTENT_REVIEW.md` report with structured findings and a verdict.

## Modes

Intent Review supports two independent configuration axes:

| Intent Mode | Review Mode | Use This |
|---|---|---|
| Direct | Code-Level | You describe intent in prose; get detailed file:line findings |
| Direct | High-Level | You describe intent; get observable behavior findings for non-technical readers |
| Assisted | Code-Level | Skill analyzes code and history to infer intent; get detailed findings |
| Assisted | High-Level | Skill infers intent from code; get findings in business language |

**Default** (no options selected) is **Assisted + Code-Level**: the skill examines your code, PR description, and git history to infer what you intended, then reviews the implementation with line-level precision. Direct mode lets you state intent explicitly. High-Level mode reformulates all findings as observable behavior (e.g., "user sees a zero instead of the real value") with a Technical Appendix mapping back to code.

## Installation

### Claude Code Plugin (Recommended)

```bash
/install github:AgwaB/skill-intent-review
```

### Manual Installation

```bash
git clone https://github.com/AgwaB/skill-intent-review.git ~/.claude/skills/intent-review
# OR create a symlink
ln -s /path/to/skill-intent-review/intent-review ~/.claude/skills/intent-review
```

### Verify

After installation, test it:

```bash
cd your-project
/intent-review
```

It will ask which scope to review (branch, last commit, custom range) and which mode you prefer. Then run the review.

## Quick Start

Say `/intent-review` in any git repo. The skill will:

1. Ask if you want to describe intent directly or let it infer from code
2. Ask if you want detailed code findings or a high-level business summary
3. Guide you to select what to review (last commit, branch vs main, custom range)
4. Ask clarifying questions about your intent (one at a time, via interactive UI)
5. Review every changed line against that intent
6. Write `INTENT_REVIEW.md` with alignment verdicts, findings, Q&A log, and decision

No setup required. No flags needed. Just invoke it.

## Workflow

**Phase 0 — Setup**: Select your Intent Mode (Direct/Assisted), Review Mode (Code-Level/High-Level), and scope (what to review).

**Phase 1 — Intent**: In Assisted mode, the skill gathers intent from PR descriptions, commit messages, comments, and code analysis. In Direct mode, you describe it. Follow-up questions resolve ambiguity until intent is confirmed. Then the skill reads all changed files and builds a model of what was actually implemented.

**Phase 2 — Review**: Line-by-line comparison of code against confirmed intent. Each change is classified as ALIGNED (matches intent), GAP (intent says to do this, but it's not implemented), DIVERGED (differs from intent—ask developer if intentional), or EXCESS (unrequested features). Code quality issues are noted only if they relate to confirmed intent.

**Phase 3 — Output**: `INTENT_REVIEW.md` is generated with:
- Metadata (scope, review mode, verdict)
- Confirmed intent statement
- Intent Alignment table (ALIGNED / GAP / DIVERGED / EXCESS)
- Code Findings with severity (Critical / Major / Minor) and intent context
- Resolved via Discussion (all Q&A log)
- Open Questions (unresolved items, if any)
- Summary and verdict (Approve / Request Changes / Comment)

## Output

Every review produces `INTENT_REVIEW.md` with structured findings. In Code-Level mode (default):

```
## Intent Alignment

| Status | Finding | Location | Justification |
|--------|---------|----------|---------------|
| ALIGNED | Adds error handling to token refresh | src/auth/handler.ts:42-58 | — |
| GAP | Rate limiting not implemented | n/a (not implemented) | Developer noted this deferred |
| DIVERGED (justified) | Silent retry instead of exponential backoff | src/auth/handler.ts:50 | "We kept it simple for this release" |
| EXCESS | Added new session duration endpoint | src/session/api.ts:120-130 | Out of scope for auth refactor |
```

In High-Level mode, findings use module/feature names and observable behavior instead of file:line, plus a Technical Appendix maps each finding back to exact code locations so developers can act on non-technical reports.

## Best Practices

Intent Review works best with **focused, well-bounded changes**. The narrower the scope, the sharper the intent alignment.

| Scope | Quality | Why |
|-------|---------|-----|
| 1 PR or feature branch | Best | Clear intent, focused review |
| Last commit | Best | Single purpose |
| Last N commits (same feature) | Good | Bounded, cohesive |
| "Review everything" | Avoid | No clear intent to align against |

Broad scope dilutes intent — when changes span unrelated modules, the skill can't distinguish ALIGNED from EXCESS effectively. If you have a large branch, let the skill suggest module-by-module review instead.

## Requirements

- git (to analyze changes)
- Claude Code (to run the skill)

## License

MIT
