# INTENT_REVIEW.md Output Template

## Template

Every INTENT_REVIEW.md must follow this structure exactly.

### Header

```
# Intent Review
```

### Metadata Section

```
## Metadata
- **Date**: <date>
- **Scope**: <scope description>
- **Changes**: N files, +X/-Y lines
- **Intent Mode**: Direct | Assisted | Direct → Assisted (fallback)
- **Review Mode**: Code-Level | High-Level
- **Intent Confidence**: High | Medium | Low (inferred from code)
- **Verdict**: Approve | Request Changes | Comment
```

### Intent Section

```
## Intent (as confirmed)
<Developer-confirmed intent statement, 1-3 sentences.
 Sources used: [plan file / PR description / direct input / etc.]>
```

### Intent Alignment Table

```
## Intent Alignment

| Status | Finding | Location | Justification |
|--------|---------|----------|---------------|
| ALIGNED | <what matches intent> | file:line | — |
| GAP | <what is missing> | n/a (not implemented) | <developer explanation if available> |
| DIVERGED (justified) | <intentional difference> | file:line | <developer explanation> |
| DIVERGED (problematic) | <unintentional difference> | file:line | <why it conflicts with intent> |
| DIVERGED (unconfirmed) | <unasked difference> | file:line | Not confirmed with developer due to question budget |
| EXCESS | <unrequested addition> | file:line | <scope creep note> |
```

### Code Findings Table

```
## Code Findings (Intent-Contextualized)

| Severity | Category | Location | Finding | Intent Context |
|----------|----------|----------|---------|----------------|
| Critical | <category> | file:line | <finding> | <how intent makes this critical> |
| Major | <category> | file:line | <finding> | <intent context> |
| Minor | <category> | file:line | <finding> | <intent context> |
```

### Discussion Section

```
## Resolved via Discussion
- Q: "<question asked>" → A: "<developer's answer>"
```

### Open Questions Section

```
## Open Questions
<Any questions the developer declined to answer or that remain unresolved>
```

### Summary Section

```
## Summary
<1-2 sentence overall assessment>
```

## Required Sections Checklist

ALL sections are mandatory in every report:
1. Metadata (with Verdict)
2. Intent (as confirmed)
3. Intent Alignment (table with Status column)
4. Code Findings (with Intent Context column)
5. Resolved via Discussion
6. Open Questions
7. Summary

## Verdict Rules

| Condition | Verdict |
|-----------|---------|
| All ALIGNED, no Critical/Major findings | Approve |
| Any GAP, DIVERGED (problematic), or Critical finding | Request Changes |
| Only Minor findings or DIVERGED (justified) | Comment |

## Status Values

| Status | Meaning |
|--------|---------|
| ALIGNED | Implementation matches confirmed intent |
| GAP | Intent mentions something not implemented |
| DIVERGED (justified) | Differs from intent, developer confirmed intentional |
| DIVERGED (problematic) | Differs from intent, developer confirmed unintentional |
| DIVERGED (unconfirmed) | Differs from intent, not confirmed due to question budget |
| EXCESS | Code adds features not mentioned in intent |
```

---

## High-Level Report Variant

When **High-Level mode** is active, the same 7 required sections are used with these adaptations:

### Metadata Adaptation
- Add `Review Mode: High-Level`
- Add `Intent Mode: Direct | Assisted`

### Intent Alignment Table Adaptation

````
## Intent Alignment

| Status | Finding | Location | Justification |
|--------|---------|----------|---------------|
| ALIGNED | <what matches intent> | <module/feature name> | — |
| GAP | <what is missing> | n/a (not implemented) | <developer explanation if available> |
| DIVERGED (justified) | <intentional difference> | <module/feature name> | <developer explanation> |
| DIVERGED (problematic) | <unintentional difference> | <module/feature name> | <why it conflicts with intent> |
| DIVERGED (unconfirmed) | <unasked difference> | <module/feature name> | Not confirmed with developer due to question budget |
| EXCESS | <unrequested addition> | <module/feature name> | <scope creep note> |
````

Note: `Location` uses module/feature names (e.g., "authentication module", "session configuration") instead of `file:line`.

### Code Findings Table Adaptation

````
## Code Findings (Intent-Contextualized)

| Severity | Category | Location | Finding | Intent Context |
|----------|----------|----------|---------|----------------|
| Critical | <category> | <module/feature name> | <observable behavior description> | <how intent makes this critical> |
| Major | <category> | <module/feature name> | <behavior description> | <intent context> |
| Minor | <category> | <module/feature name> | <behavior description> | <intent context> |
````

Note: `Finding` column describes observable behavior, not code mechanics.

### Summary Adaptation
- Written for non-technical audience
- Uses business/product language

### Technical Appendix (always generated in High-Level mode)

````
## Technical Appendix

| # | Finding (as shown in report) | Code Location |
|---|------------------------------|---------------|
| 1 | <High-Level finding text> | <exact file:line> |
| 2 | <High-Level finding text> | <exact file:line> |
````

The Technical Appendix:
- Is **always** generated (not optional) when High-Level mode is active
- Maps every finding back to exact `file:line` locations
- Enables developers to act on PM-generated reports
- Is clearly separated so non-technical readers can ignore it
