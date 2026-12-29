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

## Slice 3 - student course catalog and enrollment

| Endpoint | Integration |
| --- | --- |
| GET /courses | Published catalog, server-side search, category, level and sort; page metadata and load more |
| GET /courses/{id} | Actual course detail and enrollment state |
| GET /courses/{id}/lessons | Ordered curriculum, duration, preview and lock status |
| GET /me/courses | Enrolled courses and server completion percent |
| POST /courses/{id}/enroll | Free enrollment only, validates confirmation, refreshes course feeds |
| DELETE /courses/{id}/enroll | Confirmation dialog; updates feeds after server success |

The catalog and enrolled feeds retain already-loaded results during refresh failures within the current session. Search is debounced and late responses cannot override newer filters. Category options come from loaded course pages (no standalone category-list endpoint). Persistent offline caching, playback, lesson-level progress, paid checkout, bookmarks and other sample screens are not integrated by this slice. Course feedback uses the centralized API message policy; no fabricated playback or paid enrollment is exposed in the live detail screen. Contract tests use a fake HTTP adapter; verify live enrollment and leave on a disposable test account.


## Slice 4 - lesson playback, progress and offline checkpoints

| Endpoint | Integration |
| --- | --- |
| GET /lessons/{id} | Real article content and access checks; cached reading for enrolled learners |
| GET /courses/{id}/progress | Dedicated progress screen, server-confirmed lesson completion and continue-learning position |
| GET /lessons/{id}/playback | Signed URL, expiry, optional HLS and resume position |
| GET /media/{id}/stream | Signed stream via native video/audio player or bounded PDF viewer; no bearer token in media requests |
| PUT /lessons/{id}/progress | Timed checkpoints (12 seconds), pause, seek, exit, completion |
| POST /sync/push | Durable session-bound progress mutations after transient failure; retry on app resume and periodic reconnect checks; conflict/rejection notice |

Video and audio use native Flutter player plugins; PDF uses pdfx (30 MiB maximum). An expiring URL is renewed before opening, and a failed playback is retried once with a renewed URL before showing a manual retry. Video and audio have an explicit offline download action (see the offline media section below). Small enrolled articles are retained for up to 24 hours in session-scoped secure storage; saved copies are available under Downloads and deleted on logout. A server denial never uses the cache. Local pending progress is not counted as server-confirmed completion. Pending checkpoints are cleared on logout to prevent cross-account data access.

Verification: run flutter pub get, flutter analyze, flutter test, then stop and restart the app (native plugins require a full rebuild). Use an enrolled test account to play each available media type, pause and reopen, test offline checkpoint/reconnect, read a cached article, and compare the progress screen with course details. Signed URL expiry and the sync mutation completion field require live verification against the backend. Cross-device sync pull and background media playback are not implemented in this slice.


### Slice 4 - offline video and audio

- Download flow: verify current enrolled course and unlocked lesson, then GET /lessons/{id}/playback for a fresh signed URL and GET the original /media/{id}/stream. Do not fetch HLS segments or attach the bearer token to media URLs. A 401 on the signed stream obtains a new URL and retries once. HTTP 200, supported MIME and matching metadata/response/file lengths (when known) are required before indexing the file. 403/404/402 or explicit enrollment denial removes revoked local copies; network failures leave existing authorized copies accessible only within the lease.
- Stream chunks into a temporary private app-cache file, cap each media at 250 MiB and total media at 512 MiB, and rename atomically plus write the metadata index only on completion. Neither signed URLs nor credentials are persisted. One foreground transfer at a time, shared BLoC state, progress/cancel/retry and remove controls; incomplete files are discarded rather than treated as downloads. Retry starts over; no byte-range continuation or OS background transfer service. The OS may reclaim cache files, which are then treated as unavailable.
- Downloads tab lists real saved media and articles, file sizes and storage usage. Reopening an authorized file uses native file playback (video_player file controller or just_audio setFilePath). For an offline launch the app uses the signed-in session's cached lesson and local checkpoint, not a stale signed URL. Cached access expires 24 hours from download; the player blocks expired access; a fresh online download is required after expiry. When online, verify current lesson/media ID, enrollment and playback authorization before using the cached file. Logout, session replacement, course leave and authoritative denial revoke access; old private files are cleaned up on session end or next student startup. This is a local entitlement policy, not DRM or encryption.
- Tests: fake media adapter checks complete file write and restart, audio extension, signed URL retry, cancellation, size mismatch, non-enrolled denial, changed media ID, expired cache, session isolation, removal and offline resume. Device validation: download actual video/audio, disconnect network, reopen Downloads, play/seek, close/reopen and confirm checkpoint, reconnect and confirm sync; cancel a slow download and retry; remove a downloaded item and sign out to confirm the previous session's files are no longer available.


## Part 5 - Student activity (wishlist, lesson notes and reviews)

Swagger contract reviewed 2026-12-29. Successful response envelopes are decoded by ApiAccess; delete uses HTTP 204. This implementation does not invent or modify shared demo records during automated tests.

| Method | Endpoint | Expected success | UI |
|---|---|---|---|
| GET | /me/bookmarks | 200, paginated Course rows | More > Wishlist |
| PUT | /courses/{id}/bookmark | 200, bookmark record with courseId | Course detail bookmark |
| DELETE | /courses/{id}/bookmark | 204 | Course detail / Wishlist |
| GET | /notes | 200, paginated Note rows; q, lessonId filters | More > My notes / Lesson notes |
| POST | /notes | 201, Note | Enrolled lesson > Lesson notes > Add note |
| GET | /notes/{id} | 200, Note | Fetch current revision before edit |
| PATCH | /notes/{id} | 200, Note | Save body with rev |
| DELETE | /notes/{id} | 204 | Confirm delete |
| GET | /courses/{id}/reviews | 200, paginated Review rows | Course detail > Course reviews |
| PUT | /courses/{id}/review | 200, Review | Write/edit enrolled student's single review |
| DELETE | /reviews/{id} | 204 | Delete own review |

Notes: video/audio note creation pauses playback and captures its position; reading/PDF notes have no media timestamp. A stable client-generated note ID supports reconciliation after a lost create response; a revision conflict is shown instead of overwriting another device's changes. Editors preserve the route-local draft on API failure and guard against accidental discard. Bookmarks, notes and reviews use real REST state, explicit retry and pagination; no offline write queue is claimed for these features (general offline note/bookmark sync remains a follow-up). Review controls use the authenticated user ID; the server remains authoritative. A student may need to load further review pages to locate their previous review before editing.

Validation: test/student_activity_api_test.dart covers the 11 methods, request fields, revision conflict, and retention of previously loaded items on failure. Live backend status/error and device end-to-end verification still require a connected test account. Run flutter analyze and flutter test before committing this part.

## Part 6 - Student quizzes and assignments

| Method | Endpoint | Integration |
|---|---|---|
| GET | /courses/{id}/quizzes | Real course quiz list |
| GET | /quizzes/{id} | Quiz details, attempt count and best result |
| POST | /quizzes/{id}/attempts | Start/resume official attempt |
| GET | /attempts/{id} | Restore attempt/status and server result |
| PUT | /attempts/{id}/answers | Save full current answer set |
| POST | /attempts/{id}/submit | Server-confirmed grading |
| GET | /courses/{id}/assignments | Real course assignment list |
| GET | /assignments/{id} | Instructions and current submission |
| POST | /assignments/{id}/submission | Multipart text and/or file upload |

Access from Home > Assessments > enrolled course or Course overview > Assessments. Quiz countdown is based on serverTime/expiresAt and elapsed time; server owns the final deadline and grade. Debounced, serialized autosave sends the full answer set; unsynced edits stay in the current route and are explicitly marked pending. The most recent attempt ID is persisted per session, cleared on logout, and restored on return. The server's start endpoint can resume a running attempt. Expiry and ATTEMPT_CLOSED trigger a GET of the result. Correct answers/explanations are only decoded for submitted attempts. No offline quiz submission or durable unsent answer drafts are claimed.

Assignment file selection uses the platform file picker and Dio multipart streaming with progress; success requires a confirmed server response. Resubmission replaces the previous text/file, with a warning and explicit confirmation. Graded submissions are read-only; late status and feedback come from the server. Unknown submission outcomes require status refresh. Server errors are shown through ApiFeedback. Instructor authoring and grading are deferred.

Tests: student_assessment_api_test.dart covers all nine routes, full-answer payload, result disclosure, multipart text, and closed attempt error. Device testing: start/resume, single/multi-select, lose network and retry save, timer expiry, result, text/file submissions, resubmit, grade and late result using test accounts. Run flutter pub get, flutter analyze and flutter test; stop and restart the app because file_picker is a native plugin.

Live verification (2026-12-29): the seeded student account returned 11 enrollments. SQL Basics and State Management with Bloc returned HTTP 200 with empty quiz and assignment lists. Flutter for Beginners returned one quiz (Flutter basics, maxAttempts: null) and one assignment (Build a counter app, mySubmission: null). The quiz decoder now accepts nullable limits, and the list distinguishes confirmed empty responses from API failures. No quiz attempts or submissions were created in this verification.

## Parts 7 and 8 - Course discussion and notifications

| Operation | Endpoint | Expected response |
| --- | --- | --- |
| Discussion history | GET /courses/{id}/messages | 200, cursor metadata; 403 if not enrolled |
| Send message | POST /courses/{id}/messages | 201, message; stable clientId for retry |
| Delete message | DELETE /messages/{id} | 204 |
| Notification list | GET /notifications | 200, page metadata; optional unread filter |
| Unread count | GET /notifications/unread-count | 200, count |
| Mark read | POST /notifications/{id}/read | 204 |
| Mark all read | POST /notifications/read-all | 204 |

Student route: enrolled course > Course overview > Course discussion. All three
roles: workspace bell / Notifications. Real REST data replaces preview data
in these routes. A foreground, authenticated WebSocket shares live events
between features; session changes stop it, reconnection uses backoff, and
discussion catch-up uses the after cursor. Messages deduplicate by server ID;
failed sends retain their route-local draft and reuse clientId. Server errors
use ApiFeedback. Debug socket logs show event types and connection state only.

REST is the source of truth. If real-time delivery is unavailable, refresh
manually; the foreground unread badge also polls every 60 seconds. Historical
message deletions outside the latest page may require reopening the discussion.
Drafts are not persisted across app termination. Instructor course-management
discussion entry points will connect when instructor course APIs are integrated.
Native background push (FCM device registration) remains deferred until Firebase
configuration is supplied. No fake notification is generated for an empty account.

Contract tests: test/discussion_notification_api_test.dart (mock HTTP adapter;
not a live backend or device WebSocket test).

## Part 9 - Student purchases and certificates

Swagger contracts reviewed on 2026-12-29. No live purchase, mock completion or certificate issuance was performed by the development agent.

| Method | Endpoint | Integration |
| --- | --- | --- |
| POST | /courses/{id}/checkout | 201, order + paymentUrl |
| GET | /orders/{id} | 200, authoritative order status |
| GET | /me/orders | 200, paginated payment history |
| POST | /courses/{id}/certificate | 200, issue or return an existing certificate (safe to repeat) |
| GET | /me/certificates | 200, paginated certificate list |
| GET | /certificates/verify/{serial} | 200, public verification record |
| GET | /certificates/{id}/pdf?token=... | 200, signed PDF; 401 on expiry |

Student routes: Explore > paid published course > Checkout; More > Payment history; completed enrolled course > Course certificate; More > Certificates > PDF / Verify. Checkout scans paginated order history before creating an order. A pending order blocks additional payment creation. A lost response is reconciled via order history (no blind automatic POST retry). Backend may issue mock or SSLCommerz payment URLs: open the HTTPS URL using the native external browser, never directly invoke the mock-completion endpoint. This deliberately differs from the suggested in-app WebView; return to the app manually. Foreground resume, order.updated WebSocket events and explicit status checks fetch GET /orders/{id}; URL results and socket payloads never grant access. Returning to course detail refreshes enrollment. Existing pending orders returned by history have no payment URL in the documented schema; they can be checked but cannot be resumed after process termination. Server-side idempotency across devices is not guaranteed by the documented contract.

Certificates require server-confirmed completion. Certificate verification uses the public JSON API; PDF uses its signed URL with no bearer, rejects unrelated origins/paths, is capped at 15 MiB, and renews once by repeating the claim if a signed URL expires. PDF stays in memory unless the student explicitly saves a copy with the native file picker. Signed URLs are redacted in debug logs. Server errors use ApiFeedback. The browser result page and mock completion operations are gateway-only, not directly called by the Flutter API layer.

Contract tests: test/student_commerce_api_test.dart (mock adapter). Device test Android after a full restart/rebuild: use an authorized test account, create a paid order, review provider and amount, open the gateway, return after mock cancellation/failure/success if available, check order and enrollment; try offline refresh and duplicate pending prevention. Complete a course before claiming, open/save the official PDF, check its serial, and verify invalid serial error. Actual external gateway configuration, signed URL shape, native browser and PDF save behavior require device validation; no live result is claimed.

## Part 10 - Instructor and admin dashboards / course management

Swagger reviewed 2026-12-29. Both roles now use the same real management data layer, with their existing role theme and navigation. No shared demo course was created, edited, published, archived or deleted by the development agent.

| Method | Endpoint | Expected response |
| --- | --- | --- |
| GET | /dashboard?days=7 | 200, role-scoped totals, daily enrollment/revenue, top courses |
| GET | /courses | 200, paginated courses; instructorId, q, status |
| GET | /courses/{id} | 200, current course and rev |
| POST | /courses | 201, draft course |
| PATCH | /courses/{id} | 200, updated course; send rev |
| PUT | /courses/{id}/status | 200, confirmed status |
| DELETE | /courses/{id} | 204, no body |
| GET | /courses/{id}/students | 200, learner rows with enrolledAt and percent |

Instructor: Dashboard > Top courses, My Courses > search/status filters > course workspace > Edit / Learners / Course discussion. Admin: Dashboard > Top courses, Courses > equivalent management route. Create course from the course list; instructor also has a More shortcut. The list sends the signed-in instructorId for instructors, and the backend still enforces all permissions. Course detail checks owner before enabling management. Dashboard and lists refresh after returning from course/editor routes; pagination/search discard stale responses. Dashboard errors retain the last loaded data with an explicit warning; no fabricated metrics.

Course creation is a draft, and editing passes the last server revision. A revision conflict blocks another save until the editor is reopened from refreshed detail. Ambiguous creation outcomes block repeated submission and prompt list reconciliation. Status transitions are limited to the documented draft→published, published→draft (no students), published→archived and archived→published. Publish requires lessons; delete is gated on no enrolled students and explicit confirmation; the server remains authoritative. No automatic retries on mutations except the existing authentication-expiry recovery. Thumbnail supports an optional HTTPS URL; unchanged thumbnails are not resent. Thumbnail clearing and local media upload are not enabled in this part. Existing course discussion uses the already integrated message API and socket. Lesson authoring, uploads, assessment management/grading, and admin user directory/actions remain future slices.

Contract tests: test/management_api_test.dart uses fake responses and covers the eight operations, role filters, revision conflict, ownership and stale searches. Device checks: sign in as instructor and admin separately, verify dashboard values, search/filter, create an authorized disposable course draft, change its fields and confirm persistence, inspect an existing course's learner roster and discussion, test only permitted status transitions on disposable data, then delete the disposable draft. Do not modify shared seeded courses just to test destructive actions. Run flutter analyze --fatal-infos and flutter test before committing.

## Part 11 - Curriculum and media management

Swagger reviewed 2026-12-29. Instructor and admin share the live curriculum and media data layer.

| Method | Endpoint | Expected response |
| --- | --- | --- |
| GET | /courses/{id}/lessons | 200, lesson list |
| POST | /courses/{id}/lessons | 201, created lesson |
| GET | /lessons/{id} | 200, authoritative lesson and rev |
| PATCH | /lessons/{id} | 200, updated lesson; send rev; 409 on conflict |
| DELETE | /lessons/{id} | 204 |
| PUT | /courses/{id}/lessons/order | 200, server-confirmed list; submit the complete ordered lessonIds |
| GET | /media | 200, paginated files |
| POST | /media | 201, multipart file |
| GET | /media/{id} | 200, authoritative file and processing status |
| POST | /media/{id}/hls | 200, processing request; 503 if not configured |
| DELETE | /media/{id} | 204, 409 if in use |

Instructor: My Courses > course > Manage lessons > Add lesson / edit / move / delete; More > Media library. Admin: Courses > course > Manage lessons or Media library. Article lessons have reading content; video, audio and PDF lessons attach a media ID from the library. Preview flag and optional duration are editable. The entire reordered ID list goes to the server; mutations are serialized and conflicting or ambiguous writes require reconciliation. Course detail refreshes after curriculum changes.

The media library uses the native picker and a streamed multipart upload, with progress and cancellation. File-type validation happens before the request; 250 MiB is an intentional client-side cap, not a documented backend limit. Upload confirmation differs from HLS readiness. A foreground WebSocket media.processed event triggers a fresh GET; the detail screen also polls while processing and foregrounded. Refresh manually if socket events are unavailable. Cancelled or ambiguous uploads require refreshing before retry; no automatic multipart retry. Backend validation, media-in-use conflicts and unconfigured HLS use ApiFeedback. No OS-level background upload is promised. Course thumbnail selection sends the uploaded image path, as documented by the API (rather than a signed playback URL).

Contract tests: test/teaching_api_test.dart uses an HTTP adapter, covering all 11 operations, multipart file type and pre-request cancellation, mismatched reorder response and revision conflict. No live media or lesson mutations were performed by the developer agent.

Device checks: use an authorized disposable draft, add article/video/audio/PDF lessons with small test files, set free preview and duration, edit and reorder, refresh and verify persistence, then delete only your disposable lesson. Upload an image through course edit and save its thumbnail. Inspect media details and processing, cancel an upload and refresh, verify backend errors when applicable. Avoid deleting shared existing files or lessons. Existing student playback is Part 4; check the newly created lessons through the student role when authorized. Run flutter analyze --fatal-infos and flutter test before committing.

## Offline pull and admin users

GET /sync/pull (200, 400 INVALID_CURSOR) verified live with three pages of 100/100/63 changes, all six entity types. Uses session-bound request and serial atomic envelope updates, foreground reconnect/app resume/sync.changed, tombstones and one reset. Pull snapshots populate offline course, wishlist, note and confirmed progress views; cached notes/wishlist read-only, progress remains the only durable offline mutation. Existing authorized media and article storage controls remain separate. The owner verified the implementation in the approved checkpoint.

Admin GET/POST /users and GET/PATCH/DELETE /users/{id} wired to live Users and Create user flows. List page/limit/q/role, create 201, detail/edit 200, delete 204. Use server validation/conflicts via centralized feedback. Protect own account and confirm role/status/delete changes; server enforces admin role. No live writes performed by agent. Mock contract tests cover all five endpoints. The owner verified the implementation in the approved checkpoint.

## Android push registration

The Android runtime requires the local Firebase client configuration described in [Firebase setup](FIREBASE_SETUP.md). It uses the Firebase registration token required by the LMS contract. On login and resume, the app checks existing notification permission. Users can enable permission from Notifications. Token changes register again in the active session. Logout cancels pending registration and attempts to remove the local Firebase token. The LMS backend manages server registration removal on logout.

PUT /me/device sends `{token, platform: "android"}`. Only HTTP 204 confirms registration. Swagger documents 401 and 422. A live anonymous probe returned 401 TOKEN_MISSING in the standard error envelope. Validation identifies the rejected device fields, retry honors 429 Retry-After, and unavailable or unexpected responses use the existing feedback policy. A registration response does not verify Firebase delivery.

Foreground messages trigger an authoritative Notifications and unread-count refresh. For notification payloads shown by Android in the background, tapping opens the signed-in notifications inbox. Real registration, logout delivery isolation, and foreground/background/cold-start delivery require a configured client and the server's matching Firebase project. iOS push needs its client, APNs, signing and native setup.

## Instructor and admin quiz management

From Assessments select a managed course, or open **Courses → course → Manage quizzes**. Instructor requests are limited to owned courses, and the server remains authoritative for authorization.

| Method and path | Success | Documented errors |
| --- | --- | --- |
| GET /courses/{id}/quizzes | 200 with quiz list | 401, 404, 422 |
| POST /courses/{id}/quizzes | 201 with quiz | 401, 403, 404, 422 |
| PATCH /quizzes/{id} | 200 with quiz | 401, 403, 404, 422 |
| DELETE /quizzes/{id} | 204 | 401, 403, 404, 422 |
| GET /quizzes/{id}/questions | 200 with question array and correct indexes | 401, 403, 404, 422 |
| GET /quizzes/{id}/results | 200 with attempt array and pagination meta | 401, 403, 404, 422 |

The editor supports the documented limits and clears optional time and attempt limits with JSON null. Edit loads the answer key on demand. Saving changes to questions sends the full list after confirmation, while an unchanged question set is omitted from PATCH. Results display server scores and allow pending values for in-progress attempts. The app uses server field validation and blocks repeat saves after an ambiguous outcome until the user reconciles the quiz list.

Live anonymous GET probes for list, questions and results returned 401 TOKEN_MISSING. Contract tests cover documented success and error paths. Authenticated device verification still needs an authorized instructor or admin and a disposable course and quiz. Verify creation, metadata-only edit, question replacement, student attempt results, pagination, deletion and role restrictions. Assignment authoring and grading remain pending.
