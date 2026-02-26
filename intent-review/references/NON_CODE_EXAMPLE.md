# Non-Code Mode Transformation Examples

Non-Code mode is a **translation layer** over the same analysis. The skill reads all code and identifies exact `file:line` locations internally, but presents questions and findings using observable behavior and business impact instead of implementation details.

## Transformation Principle

**Strip HOW (implementation) → Keep WHAT (behavior) and WHY (impact)**

Preserve causality chains: "If X happens → Y occurs → user sees Z"

---

## 12 Transformation Categories

### 1. File/Line Reference

| Code-Level | Non-Code |
|---|---|
| In `src/auth/handler.ts:67` | In the authentication module |
| `src/session/config.ts:9` has a hardcoded value | The session configuration uses a hardcoded value |
| `tests/auth.test.ts:45` is missing a case | The authentication test suite is missing a case |

### 2. Variable/Function Names

| Code-Level | Non-Code |
|---|---|
| `currentValue=0` after null return | The current value becomes zero after a failed lookup |
| `handleAuth()` is called without validation | The login handler runs without checking input first |
| `tokenExpiry` is set to `Date.now()` | The token expiration is set to the current time |

### 3. Implementation Detail

| Code-Level | Non-Code |
|---|---|
| `null` is returned and upserted into the database | The failed result is saved to the database |
| `activeTokens.delete(userId)` is never called | Used tokens are not cleaned up after verification |
| Uses `Array.push()` instead of a Set for deduplication | Duplicate entries are not prevented |

### 4. Code Flow

| Code-Level | Non-Code |
|---|---|
| Middleware verifies token before handler executes | The system checks authentication before processing the request |
| `validateInput()` is called after `saveToDb()` | Input is validated after it has already been saved |
| The `catch` block swallows the error silently | Errors are silently ignored instead of being reported |

### 5. Data Structure

| Code-Level | Non-Code |
|---|---|
| Returns `{ data, error, meta }` envelope | Returns a structured response |
| `TokenPayload` interface is missing the `role` field | The token data is missing user role information |
| Uses `string[]` instead of `Map<string, Token>` | Uses a flat list instead of an indexed lookup |

### 6. Error/Stack Trace

| Code-Level | Non-Code |
|---|---|
| `TypeError: Cannot read property 'token' of undefined` at handler.ts:42 | An error occurs during authentication processing |
| `Promise rejection unhandled` in fetchUserData | The user data request fails without error handling |
| `RangeError: Maximum call stack size exceeded` in recursive resolver | The system crashes due to an infinite loop in data resolution |

### 7. API/Network Detail

| Code-Level | Non-Code |
|---|---|
| `POST /api/v1/users` returns `HTTP 500` | Creating a new user results in a server error |
| `GET /analytics?token=RLUSD` times out after 30s | The analytics query for RLUSD tokens takes too long and fails |
| Response header `X-Rate-Limit` is missing | Rate limiting information is not included in the response |

### 8. Config/Environment Variables

| Code-Level | Non-Code |
|---|---|
| `process.env.SESSION_TIMEOUT` is hardcoded to `3600` | The session timeout is hardcoded instead of being configurable |
| `config.REDIS_URL` falls back to `localhost` | The cache connection defaults to a local-only setup |
| Feature flag `ENABLE_2FA` is not checked | The two-factor authentication toggle is not respected |

### 9. Security/Privacy

| Code-Level | Non-Code |
|---|---|
| JWT secret stored in plain text in `config.ts` | The authentication secret is exposed in the codebase |
| `res.json({ error: e.stack })` leaks internals | Error responses reveal internal system details |
| `password` field is logged in `debug()` output | User passwords appear in system logs |

### 10. Performance/Concurrency

| Code-Level | Non-Code |
|---|---|
| Race condition in `Promise.all([fetchA, fetchB])` | Simultaneous requests may produce inconsistent results |
| N+1 query in `users.map(u => db.getProfile(u.id))` | Loading user profiles generates excessive database calls |
| No pagination on `SELECT * FROM events` | Loading all events at once may cause slowdowns with large datasets |

### 11. Test Code Reference

| Code-Level | Non-Code |
|---|---|
| `test('should throw on invalid token')` is missing | There is no test for invalid token handling |
| `describe('2FA flow')` has no edge case coverage | The two-factor authentication tests do not cover edge cases |
| Mock for `sendEmail()` does not verify arguments | The email notification test does not verify correct content |

### 12. Type/Interface Definition

| Code-Level | Non-Code |
|---|---|
| `AuthResponse extends BaseResponse<TokenPayload>` mismatch | The authentication response structure does not match the expected format |
| `UserProfile` is missing the `preferences` field | User profile data does not include preference settings |
| `AnalyticsQuery` allows `blockchain: string` but should be an enum | The blockchain filter accepts any text instead of valid options only |

---

## Causality Preservation Rule

The trigger → intermediate → user-impact chain must always be preserved, even when code details are stripped.

### Example: TVL Dashboard Zero-Drop

**Code-Level:**
> When live TVL fetch returns `null`, `currentValue` is set to `0` via the fallback in `calculateMetrics()`. For open-ended queries without `endDate`, this `0` is upserted as today's data point in `saveDailyMetrics()`, causing the dashboard chart to show TVL dropping to zero.

**Non-Code (BAD — causality broken):**
> There may be a display issue on the dashboard.

**Non-Code (GOOD — causality preserved):**
> When the live TVL data fetch fails → the value defaults to zero → and this zero is saved as today's data point → causing the dashboard to show TVL suddenly dropping to zero.

### Example: Authentication Token Reuse

**Code-Level:**
> After successful 2FA verification at `src/auth/2fa.ts:22`, `activeTokens.delete(request.userId)` is never called, so the same token passes `verifyToken()` on subsequent calls indefinitely.

**Non-Code (BAD):**
> There is a token handling issue.

**Non-Code (GOOD):**
> After successful two-factor authentication → the used token is not invalidated → allowing it to be reused indefinitely → which means a leaked token could grant permanent access.

### Example: Error Information Leak

**Code-Level:**
> `AuthError.toResponse()` at `src/auth/error.ts:16` includes `this.stack` and `this.details` as `internalDetails` in the JSON response body.

**Non-Code (BAD):**
> Error responses need improvement.

**Non-Code (GOOD):**
> When authentication fails → the error response includes internal system details (stack traces, internal paths) → which could help an attacker understand the system's internals.
