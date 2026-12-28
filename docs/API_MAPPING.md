# LMS API mapping — verified Swagger operation list

Reviewed the supplied Swagger UI: https://jobs-task-api.bornocode.com/docs on 2026-12-28.
REST base: https://jobs-task-api.bornocode.com/api/v1
WebSocket: wss://jobs-task-api.bornocode.com/ws

This maps documented operations, not proof that every integration has been executed. Validate role/ownership, bodies, pagination, status and side effects per operation before wiring its UI. No test account was modified in this review.

## Common protocol

- Success: `{"success":true,"data":...,"meta":...}`; meta on lists. 204 no body.
- Error: `{"success":false,"error":{"code","message","details","requestId"}}`.
- 401 TOKEN_EXPIRED: refresh once, retry rejected request. Other invalid/revoked token/session codes: sign-in. MEDIA_URL_EXPIRED: fetch fresh playback.
- 402 PAYMENT_REQUIRED: checkout. 403 FORBIDDEN/NOT_ENROLLED/ACCOUNT_DISABLED: gate access. 404 remove authoritative deleted local copy.
- 409 conflicts/state transitions: reload/reconcile. 422 field validation. 429 respect Retry-After; 500/502 backoff on safe requests. 503 FEATURE_NOT_CONFIGURED: hide/disable optional feature.
- Never blindly retry arbitrary writes, checkout, or submissions.

## Shared authentication, profile, notifications

| Method | Path | UI / feature |
|---|---|---|
| POST | /auth/register | Public registration (always student) |
| POST | /auth/login | All-role login (email, password, deviceName) |
| POST | /auth/refresh | Single-use refresh token rotation |
| POST | /auth/logout | Current device logout (204) |
| POST | /auth/logout-all | All devices logout |
| GET | /auth/sessions | Device management |
| DELETE | /auth/sessions/{id} | Revoke device |
| POST | /auth/forgot-password | Email reset code (may be unconfigured) |
| POST | /auth/reset-password | email, code, newPassword |
| POST | /auth/google | Optional Google ID token; server configuration required |
| GET/PATCH | /me | Profile |
| POST | /me/password | Change password |
| GET | /notifications | Notification list |
| GET | /notifications/unread-count | Badge |
| POST | /notifications/read-all | Mark all read |
| POST | /notifications/{id}/read | Mark one read |
| PUT | /me/device | Register FCM device (configuration dependent) |

Token pair includes accessToken, refreshToken, accessTokenExpiresAt, sessionId; login/register/Google also returns user {id,name,email,role,isActive,createdAt,updatedAt}. Roles: student, instructor, admin. Never allow public role selection.

## Student learning

| Method | Path | UI / feature |
|---|---|---|
| GET | /courses | Catalog, search, filters, pagination |
| GET | /courses/{id} | Course detail & access state |
| GET | /courses/{id}/lessons | Ordered curriculum |
| GET | /lessons/{id} | Lesson detail |
| POST/DELETE | /courses/{id}/enroll | Enroll / leave (check free vs paid) |
| GET | /me/courses | Enrolled courses & completion |
| GET | /courses/{id}/progress | Course progress |
| PUT | /lessons/{id}/progress | Position / completion (online) |
| GET | /lessons/{id}/playback | Signed media URL, optional HLS, resumeAtSeconds |
| GET | /media/{id}/stream | Stream/download authorized media via playback URL |
| GET | /media/{id}/hls/{file} | HLS playlist/segments; use returned URL |
| GET/POST | /notes | Search / create timestamped notes |
| GET/PATCH/DELETE | /notes/{id} | Note detail/edit/delete |
| PUT/DELETE | /courses/{id}/bookmark | Wishlist toggle |
| GET | /me/bookmarks | Wishlist |
| GET | /courses/{id}/reviews | Reviews |
| PUT | /courses/{id}/review | My review |
| DELETE | /reviews/{id} | Author/admin delete |
| GET/POST | /courses/{id}/messages | Cursor-paginated course chat/history and send |
| DELETE | /messages/{id} | Author/course instructor/admin moderation |
| POST | /courses/{id}/certificate | Claim finished-course certificate |
| GET | /me/certificates | My certificates |
| GET | /certificates/{id}/pdf | PDF |
| GET | /certificates/verify/{serial} | Verify certificate |

Course includes title, description, category, level, status, thumbnail, instructor, lessonCount, studentCount, isEnrolled, isBookmarked, price, ratingAverage, ratingCount, rev. Lesson includes position, type (video/audio/article/pdf), content, mediaId, durationSeconds, isPreview, isLocked, rev. **The documented Lesson schema has no module field**; default to an ordered list, not inventing backend module IDs. Show article/audio/PDF appropriately. Progress status is in_progress or completed. Course statuses draft/published/archived. Download actual authorized URL in private storage; expired signatures require new playback. Cached lesson entitlement and cleanup must be enforced.

## Assessment — connection required

| Method | Path | UI / feature |
|---|---|---|
| GET | /courses/{id}/quizzes | Quizzes and best result |
| GET | /quizzes/{id} | Quiz info (without questions) |
| POST | /quizzes/{id}/attempts | Start/resume running attempt |
| GET | /attempts/{id} | Attempt/result |
| PUT | /attempts/{id}/answers | Save answers |
| POST | /attempts/{id}/submit | Submit and score |
| GET | /courses/{id}/assignments | Assignments with my submission |
| GET | /assignments/{id} | Assignment detail |
| POST | /assignments/{id}/submission | Submit text, file, or both |
| GET | /assignments/{id}/submissions | Instructor/admin review as permitted |
| PUT | /submissions/{id}/grade | Grade/change grade as permitted |

Quiz timer uses serverTime/expiresAt (not device wall clock alone); quiz attempts status in_progress/submitted. Assignment status submitted/graded, may be late. Keep draft safely, but server confirmation is authoritative.

## Payment — online only

| Method | Path | UI / feature |
|---|---|---|
| POST | /courses/{id}/checkout | Begin paid-course checkout |
| GET | /orders/{id} | Authoritative order status |
| GET | /me/orders | Transaction history |
| GET | /payments/result | Browser payment result page |
| GET/POST | /payments/mock/{id} | Development-only mock payment page and completion |

Order includes amount, currency, provider (sslcommerz/mock), status (pending/paid/failed/cancelled). Launch returned paymentUrl and verify order on return/reconnect; never unlock paid course until backend confirms enrollment. Do not expose mock completion as a production action.

## Instructor and Admin

| Method | Path | UI / feature |
|---|---|---|
| GET | /dashboard | Role-specific dashboard (instructor/admin) |
| GET | /courses/{id}/students | Enrolled students/completion |
| POST | /courses | Create draft course |
| PATCH/DELETE | /courses/{id} | Update/delete course |
| PUT | /courses/{id}/status | Publish/unpublish/archive |
| POST | /courses/{id}/lessons | Add lesson |
| PUT | /courses/{id}/lessons/order | Reorder |
| PATCH/DELETE | /lessons/{id} | Edit/delete lesson |
| POST | /media | Upload video/audio/image/PDF |
| GET | /media | My uploads |
| GET/DELETE | /media/{id} | Upload detail/delete |
| POST | /media/{id}/hls | Reprocess HLS |
| POST | /courses/{id}/quizzes | Create quiz |
| PATCH/DELETE | /quizzes/{id} | Update/delete quiz |
| GET | /quizzes/{id}/questions | Editing questions with answers |
| GET | /quizzes/{id}/results | Student attempts |
| POST | /courses/{id}/assignments | Create assignment |
| PATCH/DELETE | /assignments/{id} | Edit/delete assignment |
| GET/POST | /users | Admin: list/search/create users |
| GET/PATCH/DELETE | /users/{id} | Admin: detail/change name/role/active state/delete |

Dashboard schema has totals (courses, publishedCourses, students, enrollments, completionPercent, revenue, averageRating, submissionsToGrade), daily enrollments/revenue, topCourses. Do not invent unanswered questions or new-users-this-week metric from dashboard. Permission and ownership rules must be checked for each write. Prioritize dashboard, course listing/learner view, grading and admin user directory/actions before authoring workflows.

## Offline sync + WebSocket

- POST /sync/push: locally persist changes with unique mutationId; send bounded batches, retry same mutation IDs, process each result separately. Resolve revision conflicts according to the response. Not a general-purpose queue for payments, quizzes, assignments.
- GET /sync/pull?cursor=...: apply changes and persist cursor atomically, continue while hasMore. On INVALID_CURSOR reset pull safely. User-specific database and cursor; clear on sign-out per docs.
- WebSocket type/data/requestId envelope. Authenticate via bearer header or auth frame within 10s; re-auth on refreshed token. subscribe/unsubscribe course, send message with clientId, typing, ping. Receive auth.ok, ack, message.created/deleted, typing, sync.changed, notification.created, order.updated, media.processed, pong, error.
- 4401 refresh/reconnect; 4403 revoked → login; other disconnects backoff + jitter; recover messages with after=lastSeq. Pull on reconnect, resume and sync.changed.
- GET /health, GET /dev/errors/{status}, GET /dev/slow: diagnostics/test only, no production learner-facing controls.
