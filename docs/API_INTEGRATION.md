# API integration

## Slice 1 - authentication and profile

Verified the request examples in the supplied Swagger UI on 2026-12-29. No shared demo account was modified during implementation.

| Endpoint | Integration |
| --- | --- |
| POST /auth/register | Validated student signup, secure token persistence, role gate |
| POST /auth/forgot-password | Request a reset code; handle unavailable mail service and server errors |
| POST /auth/reset-password | Reset with email, six-digit code and newPassword |
| PATCH /me | Update the name only; persist the server-confirmed user without replacing rotated tokens |

Existing login, session restore, token refresh and logout use the original auth repository and interceptor. The new route-scoped account action Cubit guards duplicate requests and surfaces errors without claiming success before confirmation. No password or reset code is logged or persisted by the new flows. Profile updates are session-bound.

Verification: run flutter analyze and flutter test; account_api_test.dart uses a fake Dio adapter for request/response contracts. For a live smoke test, create a disposable student account using a unique email; do not change demo-account passwords. Recovery email may be unavailable if the server returns FEATURE_NOT_CONFIGURED.

## Next slices

- Student catalog, enrolled courses, curriculum, progress and playback.
- Student activities, checkout and assessments.
- Instructor and admin management endpoints.
- Offline persistence, sync queue, reconnect, notifications and WebSocket reconciliation.

UI-only features outside the completed slice are not proof of functioning backend integration.
## Debug network logs

Run the app with flutter run (debug mode). Both the public authentication and authenticated Dio clients emit boxed logs with a matching request number, HTTP method/path, safe query/body preview, HTTP status, elapsed time, response envelope, and API error code. A refreshed-token retry gets a new request number and a retry label. Decode errors are shown separately from a successful HTTP response.

Passwords, tokens, email addresses, signed URLs, headers, private free text and unknown scalar values are omitted or redacted. Large payloads are bounded; logs are diagnostic previews, not byte-for-byte responses. Profile and release builds never enable this logger. Disable it in debug with flutter run --dart-define=API_LOGS=false.

## Auth response verification (2026-12-29)

Observed in the LMS Swagger UI:
- Wrong email, wrong password, and both wrong: 401 INVALID_CREDENTIALS, "Email or password is incorrect". No account enumeration.
- Forgot-password: 204 no response body on the user's existing request. Swagger intentionally does not reveal whether an email exists; without SMTP the server may print the code in its console. A 204 is request acceptance, not proof of email delivery.
- Fresh test session login succeeded; authenticated logout returned 204; GET /me with that same token returned 401 SESSION_REVOKED. An earlier unauthorized logout had returned 401 TOKEN_MISSING.
- Do not reset passwords for shared demo users. SMTP/code delivery and successful reset remain unverified.

ApiFeedback preserves documented field errors, conflict messages, and retry-after seconds, while giving readable network and server failures. Logout refreshes an expired token once and clears local credentials even if remote confirmation fails. Recovery resend has a 60-second cooldown.

CI remediation: main's failed run 52363934539 showed 101 deprecated-member infos from the newer unpinned Flutter SDK; tests never ran. CI now pins the locally verified Flutter SDK version 3.44.8. Re-run the strict formatting, analysis and test checks without disabling lint rules.

## Slice 2 - profile and session management

Swagger reviewed on 2026-12-29. Google Sign In deliberately deferred.

| Endpoint | Contract and behavior |
| --- | --- |
| GET /me | 200 user; refresh on profile entry and pull-to-refresh, retain saved identity when offline |
| PATCH /me | 200 user; update only name, preserving rotated credentials |
| POST /me/password | 204, currentPassword and newPassword; logs out other devices, keeps the current session; 422 for validation or wrong current password |
| GET /auth/sessions | 200 array with id, deviceName, createdAt, lastUsedAt, expiresAt, isCurrent |
| DELETE /auth/sessions/{id} | 204, 404 or 422; remove device only after success, clear local session when revoking this device |
| POST /auth/logout-all | 204, authenticated; clear secure session and return to sign-in after confirmed success |

All use the existing authenticated Dio client, session-bound requests and centralized API feedback. The device list keeps its last loaded data when refresh fails. Confirmation dialogs guard destructive session actions. Contract tests use fake adapters; live destructive operations must be tested on a disposable account rather than shared demo accounts.

### Device names and profile refinement

Login and registration pass the manufacturer/model fields obtained from the native platform as a readable deviceName (Android Build.MANUFACTURER/Build.MODEL, iOS UIDevice.model). No serial number, persistent hardware ID or personal device name is collected. Detection failure uses the platform label. Android may report a manufacturer's model number instead of its retail name; iOS generally reports iPhone or iPad. Previously registered sessions retain the original backend label; sign out and back in to create a newly named session. The session list shows actual server-provided labels, date/time and the current-device marker. The profile screen fetches on entry and automatically reflects a successful PATCH using AuthBloc; the toolbar refresh action is removed. Swagger GET/PATCH /me has no avatar field or avatar-linking endpoint; profile photo upload is intentionally not exposed.
