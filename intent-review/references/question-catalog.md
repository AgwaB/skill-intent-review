# Question Catalog

Referenced by SKILL.md Phases 1 and 2.

## 6 Question Categories (in order)

| Order | Category | Phase | Purpose | Example |
|-------|----------|-------|---------|---------|
| 1 | Intent Confirmation | 1 | Verify the gathered Intent Model is correct | "Your intent appears to be: sequential auth with 2FA, atomic transaction. Is this accurate?" |
| 2 | Scope Boundary | 1 | Confirm what is and is not in scope | "Changes touch both auth and session modules. Are both in scope for this review?" |
| 3 | Behavioral Assumption | 2 | Verify runtime assumptions the code makes | "This handler assumes middleware has already verified the auth token. Is that guaranteed?" |
| 4 | Intent-Code Gap | 2 | Surface mismatches between intent and implementation | "Your intent mentions retry logic, but I don't see it implemented. Is this deferred to a follow-up?" |
| 5 | Code Smell with Intent Context | 2 | Flag code quality issues contextualized by intent | "This function has 3 responsibilities. Given your intent for atomic auth, is the coupling intentional?" |
| 6 | Risk / Tradeoff | 2 | Surface architectural decisions that may conflict with intent | "You chose polling over WebSocket. If your intent is real-time updates, is 2-second polling sufficient?" |

## Question Budget

- **Phase 1** (intent confirmation): No question limit — ask until all ambiguity is resolved (both Direct and Assisted modes)
- **Phase 2** (review findings): Maximum **5** questions total (across Stage 1 and Stage 2 combined)

## Question Rules

1. One question per AskUserQuestion call
2. Prefer multiple choice when the answer space is bounded
3. Never ask what the code can answer — read the code first
4. Group related findings into a single question
5. When surfacing a potential deviation, always ask "Was this intentional?" before marking it as problematic
6. All questions that reference code must include `file:line` (Code-Level mode) or module/feature reference (High-Level mode)

## Question Quality Standard

```
BAD:  "This looks wrong"

GOOD: "In auth/handler.ts:67, the sequential flow doesn't use a transaction.
       Given your intent for atomic auth, should this be wrapped in a
       database transaction? The risk is partial auth state on failure."
```

Every finding on existing code must include:
- The exact file and line (`file:line`)
- What the issue is
- How to fix it
- Why it matters given the confirmed intent

### High-Level Mode Quality Standard

```
BAD:  "There may be a display issue on the dashboard."

GOOD: "When the live data fetch fails → the value defaults to zero →
       and this zero is saved as today's data point → causing the
       dashboard to show a sudden drop to zero."
```

In High-Level mode, every finding must include:
- Module or feature name (not file:line)
- What the observable behavior is
- What the user/business impact is
- Why it matters given the confirmed intent

## GAP Finding References

GAP findings (something not implemented) use:
- `n/a (not implemented)` for features with no logical target file
- `file:line` referencing the file where the feature would most logically be implemented

## DIVERGED Overflow Strategy

When DIVERGED candidates exceed the remaining Phase 2 question budget:

1. **Prioritize by impact**: security > correctness > behavior > style
2. **Batch similar deviations** into a single grouped question
3. **Remaining unasked** DIVERGED items are reported as `DIVERGED (unconfirmed)` with note: "Not confirmed with developer due to question budget"

## Developer Declines to Answer

When a developer declines questions ("I don't know", "skip", "just review"):
- Treat as **declined** (not uncertain)
- Do not re-ask or interpret as partial answer
- Proceed with best available intent
- Mark affected findings as unconfirmed
- Record refusal in "Resolved via Discussion"
- Note uncertainty in "Open Questions" section

## High-Level Transformation Rules

When High-Level mode is active, all Phase 2 questions and Phase 3 output are transformed.

### Principle

**Strip HOW (implementation) → Keep WHAT (behavior) and WHY (impact)**

### 12 Transformation Categories

| # | Category | Code-Level | High-Level |
|---|----------|-----------|------------|
| 1 | File/line reference | `src/auth/handler.ts:67` | "in the authentication module" |
| 2 | Variable/function names | `currentValue=0`, `handleAuth()` | "the current value", "the login process" |
| 3 | Implementation detail | "null is returned and upserted" | "the failed result is saved" |
| 4 | Code flow | "middleware verifies token before handler" | "the system checks login before processing" |
| 5 | Data structure | `{ data, error, meta }` envelope | "a structured response" |
| 6 | Error/stack trace | `TypeError: Cannot read 'token'` | "an error occurs during authentication" |
| 7 | API/network detail | `POST /api/v1/users` returns `HTTP 500` | "creating a user results in a server error" |
| 8 | Config/env variables | `process.env.SESSION_TIMEOUT` hardcoded | "the session timeout is hardcoded" |
| 9 | Security/privacy | JWT secret in plain text in `config.ts` | "the authentication secret is exposed" |
| 10 | Performance/concurrency | Race condition in `Promise.all()` | "simultaneous requests may conflict" |
| 11 | Test code reference | `test('should throw on invalid token')` | "the invalid token test scenario" |
| 12 | Type/interface definition | `AuthResponse extends BaseResponse` | "the authentication response structure" |

**Abstraction depth**: Use module/feature names derived from the project's directory structure (top-level folder = module name). When unclear, use the business domain term.

### Causality Preservation Rule

Always preserve trigger → intermediate → user-impact chains:

```
BAD:  "There may be a display issue on the dashboard."
GOOD: "When data fetch fails → the value defaults to zero → causing the dashboard to show a sudden drop."
```

For detailed examples with BAD/GOOD comparisons, see `references/NON_CODE_EXAMPLE.md`.
