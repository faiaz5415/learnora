# Learnora — Engineering Handover

**Snapshot:** 29 December 2026 (Asia/Dhaka) | **Owner:** KH Faiaz Hasan
**Repository:** https://github.com/faiaz5415/learnora
**Branch:** feat/api-integration
**Read this first, then AGENTS.md and the actual source.** This is an AI/developer continuity checkpoint, not a claim of full production readiness.

## 1. Immediate instructions / latest owner priority

Continue the existing app, never restart it. Inspect git status -sb, git log -10 --oneline, the working tree and tests. This snapshot may be older than the actual code. Update the handover after each milestone.

The submission checkpoint on `feat/api-integration` adds Android push registration, instructor/admin quiz management, and updated [run and review instructions](README.md). The owner supplied the Android Firebase client config for `learnora-ee86d` and `com.faiaz.learnora`. It is installed locally at the Git-ignored `android/app/google-services.json` path. The Android debug build passed and the APK contains the expected Firebase app and project resources. Matching backend configuration and live push delivery are unverified. Quiz code and contract tests cover the five management operations. Dart formatting and Flutter analysis passed, and all 145 unit and widget tests passed at the feature checkpoint. Authenticated device QA with disposable data is pending. See [Firebase setup](docs/FIREBASE_SETUP.md) and [API integration](docs/API_INTEGRATION.md).

**Order explicitly requested by owner:**
1. Dashboard decode fix and Part 11 curriculum and media management were verified and approved by the owner in the current checkpoint.
2. Offline Sync Pull was verified and approved by the owner. Live API pagination was verified separately.
3. FCM push: Android client configuration and APK build verified. Matching backend configuration and end-to-end checks are pending.
4. Admin User Management is wired into the live admin workspace and was verified and approved by the owner.
5. Instructor quiz management code added for the five quiz operations. Verify with a disposable quiz before starting assignment authoring and grading. Google Sign-In remains optional.

For future slices, run formatting, analysis and tests and get owner approval before committing. Push and merge require separate approval. No separate demo/preview app. Do not discard current local changes.

## 2. Task and project context

Borno Code Flutter developer task: growing online education business; students depend on learning via smartphones, unstable connections, interruptions, lost progress, navigation/access issues and recurring errors. Prioritize reliable learning, offline behavior, usability, progress preservation and clear feedback over feature count.

- App name: Learnora; Flutter Android + iOS, server-assigned roles student/instructor/admin. No production role selector; public signup student only.
- Docs: https://jobs-task-api.bornocode.com/docs
- REST base: https://jobs-task-api.bornocode.com/api/v1
- WS: wss://jobs-task-api.bornocode.com/ws
- Figma: https://www.figma.com/design/xgfwn3GG9pELqrL2XaMZyg/learning_platform?node-id=0-1&p=f&t=RtfWBvye1mJzcnN8-0
- Education app design inspiration, but use distinct Learnora styling. Existing color accents student indigo, instructor teal, admin purple. Owner plans minor UI changes after integration, not redesign.
- Local project: C:\Users\Faiaz\Documents\Codex\2026-12-28\a-growing-education-business-imagine-a\learnora
- Prior coding style reference: D:\abadishai_app (read only; do not copy unrelated code). Local Muse refs: C:\Users\Faiaz\Downloads\ostad ui\by muse (optional).
- Submission: GitHub repo, run instructions, short Google Doc explaining approach/decisions/business outcomes, public Drive APK. Original brief listed deadline 27 Dec 2026; snapshot date later, so confirm submission arrangements with owner. No final APK or submission report confirmed yet.

## 3. Git checkpoint and safe multi-account handover

The earlier curriculum, offline sync and admin users checkpoint is `d696712` on `feat/api-integration`. The submission checkpoint follows it. The feature branch includes the history of `origin/main`, which contains the UI and API Parts 1–8 at this checkpoint.

| Commit | Scope |
| --- | --- |
| 6fa1db2 | Merge UI implementation |
| 0a5adbb | Auth and feedback |
| 7ee765c | Profile/device sessions |
| 012ada6 | Course catalog, playback, offline learning |
| fee8537 | Bookmarks, notes, reviews |
| 4d826e3 | Student quiz and assignment |
| 37cd889 | Discussion and notification realtime |
| 26618dd | CI remediation |
| 4f23dfd | Merge API Parts 1–8 PR #2 |
| c375001 | Part 9 checkout/certificates |
| e6fa659 | Part 10 dashboards/course lifecycle |
| This checkpoint | Part 11 curriculum/media, dashboard decode fix, offline sync pull, admin users, and FCM registration transport |

The owner verified the latest implementation and approved this checkpoint. Use `git log -1 -- PROJECT_HANDOVER.md` to identify its commit.

- Same PC/account switch: stop old agent, open same repo, inspect git status, continue local files.
- Remote clone: transfer the approved local commits or wait for an authorized push. Other accounts do not automatically see local Git history.
- Keep main stable; use feat/api-integration for integration and incremental conventional commits per part. User does not want branch per screen. Parallel tasks only with approved isolated Git worktree/clone and temporary branch; no concurrent edits in same worktree; review diffs and PR/cherry-pick.
- Never reset --hard, clean -fd, force-push, drop/stash user edits without approval. Do not commit credentials, signing keys, generated caches, APKs, or unverified third-party skill redistribution. Commit pubspec.lock.
- GitHub Actions .github/workflows/flutter_ci.yml pins Flutter 3.44.8 stable. Previous CI failed from newer SDK deprecation infos; don't weaken lint/test checks. Merge only after green CI and owner approval.

## 4. Architecture and coding conventions

Read AGENTS.md; docs/API_MAPPING.md (contracts); docs/API_INTEGRATION.md (detailed milestones, known limits and QA); docs/ARCHITECTURE.md (initial roadmap, some historical); README.md contains old UI-phase status, must update truthfully during final submission.

- Feature-first: lib/features/<feature>/{model,data,repository,bloc,presentation}, shared constants/common_widgets/helpers/networks. BLoC/Cubit, flutter_bloc, GetIt DI, Dio, typed models. Never switch to Riverpod/GetX or create alternate networking stack.
- Flow UI -> Bloc/Cubit -> repository -> ApiAccess/Dio/local storage. Business logic outside widgets, route/session-scoped state, disposed/stale guard, no duplicate writes; reuse existing navigation and role gate.
- Reusable widgets CustomButton, CustomTextField, AppCard, SkeletonCard, StatusBanner, StatusChip, StateView, UnsavedDraftGuard, RoleDetailPage, WorkspacePage/WorkspaceHeader, SectionHeader, MetricCard. AppColors, AppSizes, TextFontStyle, theme, ScreenUtil. Accessibility, responsiveness, meaningful empty/loading/failed/pending states. No fake production data or preview-only app.
- Local .agents/skills: flutter-animations, flutter-clean-ui, flutter-error-troubleshooter, flutter-localization-a11y, flutter-project-architecture, flutter-theming-design. Read relevant ones if present; adapt Riverpod examples to BLoC. They may be untracked/ignored; absence in remote clone isn't reason to rewrite.
- Flutter 3.44.8; Dart constraint >=3.8.0 <4.0.0. Existing packages flutter_bloc, bloc_concurrency, equatable, dio, get_it, flutter_secure_storage, screenutil, flutter_svg, video_player, just_audio, pdfx, path_provider, file_picker, mime; flutter_test/bloc_test. No Firebase or database dependency at snapshot.

### Source map (relative to lib/)

| Area | Paths |
| --- | --- |
| Entry/routing | main.dart, features/navigation/, features/auth/ |
| Auth and security | features/auth/data/auth_api.dart, session_store.dart, repository/auth_repository.dart, bloc/auth_bloc.dart |
| Central networking | networks/endpoints.dart, api_access.dart, dio/dio.dart, dio/auth_interceptor.dart, dio/api_log_interceptor.dart, exception_handler/api_exception.dart, exception_handler/api_feedback.dart |
| DI/session cleanup | helpers/di.dart |
| Student learning | features/student/repository/course_repository.dart, model/learning_course.dart, model/lesson_progress.dart, bloc/catalog_cubit.dart, course_detail_cubit.dart, lesson_cubit.dart, learning_progress_cubit.dart |
| Offline | features/student/repository/learning_local_repository.dart, media_download_repository.dart, model/saved_media.dart, bloc/media_downloads_cubit.dart, presentation/widgets/lesson_media_player.dart |
| Student activity | features/student/repository/student_activity_repository.dart, model/activity_page.dart, bloc/activity_* |
| Student assessments | features/student/repository/assessment_repository.dart, model/remote_assessment.dart, bloc/live_quiz_cubit.dart, live_assignment_cubit.dart |
| Checkout/certificates | features/student/repository/commerce_repository.dart, model/commerce.dart, bloc/commerce_cubit.dart |
| Discussion/realtime | features/discussion/, networks/realtime/realtime_service.dart |
| Shared profile/notifications | features/shared_account/repository/, bloc/notifications_cubit.dart, notification_badge_cubit.dart, sessions_cubit.dart |
| Management live | features/management/repository/management_repository.dart, model/remote_management.dart, bloc/management_cubits.dart, presentation/management_shell.dart, live_management_dashboard.dart, live_managed_courses_screen.dart, live_managed_course_screen.dart, live_course_editor_screen.dart, live_learner_roster_screen.dart |
| Part 11 | features/management/repository/teaching_repository.dart, model/teaching_content.dart, bloc/curriculum_cubits.dart, media_library_cubit.dart, presentation/live_lesson_manager_screen.dart, live_lesson_editor_screen.dart, live_media_library_screen.dart |
| Pending instructor | features/instructor/presentation/assessment_editor_screen.dart, instructor_assessments_screen.dart, submission_review_screen.dart; some preview UI |
| Admin users | features/admin/repository/admin_user_repository.dart, features/admin/bloc/admin_user_cubit.dart, features/admin/presentation/live_admin_user_{directory,detail,editor}_screen.dart |

## 5. Completed work and verification

UI phase completed all 3 roles, splash/auth, navigation, design system, reliability states. Some UI remains explicitly sample-based; never count it as live integration.

| Part | Functionality | Verification |
| --- | --- | --- |
| 1 | Register/login/refresh/logout/forgot/reset, auth feedback | Committed; owner tested, reset email delivery not confirmed |
| 2 | GET/PATCH profile, password change, devices/sessions, logout-all, actual native model name | Committed; owner tested |
| 3 | Catalog search/filter/pagination, course detail, enrolled courses, curriculum, free enroll/leave | Committed; owner tested |
| 4 | Actual video/audio/PDF/article, signed URL renewal, progress, offline queue and actual media downloads | Committed; owner tested; sync pull added in the current checkpoint |
| 5 | Wishlist, notes, reviews; revisions and errors | Committed; owner tested |
| 6 | Quiz list/details, attempts/timer/autosave/results; assignment text/file submit | Committed; owner tested |
| 7 | Course discussion history/send/delete, socket catch-up and dedup | Committed; owner tested |
| 8 | Notification list/unread/mark read/all/realtime badge | Committed; FCM pending |
| 9 | Checkout, payment history/order verify, certificate claim/verify/PDF | Committed; owner confirmed testing |
| 10 | Dashboard and course list/detail/create/edit/delete/status/learners for both management roles | Committed; owner previously passed tests, dashboard decode fix owner-verified |
| 11 | Lesson authoring/reorder/delete, uploads/library/HLS, image thumbnail selection | Committed; owner verified and approved |

Known observations/limitations:
- Wrong email, password or both: 401 INVALID_CREDENTIALS, same message, no enumeration. Forgot-password 204 means accepted not email delivered; SMTP/code delivery unverified. Logout 204 then same token GET /me SESSION_REVOKED. Never change shared demo passwords.
- Profile only supports name; no avatar field in API. Actual device names use Android manufacturer/model and generic iOS model, existing sessions retain original label.
- Seed student: Flutter for Beginners returned quiz and assignment; SQL Basics and State Management with Bloc returned empty arrays. Empty is not error; quiz maxAttempts null allowed.
- Offline article cache + private media authorized for 24h, session-bound, logout purges, no DRM/range resume/background service claim. Progress queue exists only for progress; notes/bookmarks not durable offline writes yet.
- Checkout launches gateway URL in native browser; order/enrollment server authoritative. Pending history may lack payment resume URL. Certificate requires server completion; signed PDF expiry renewed. Do not manually call development mock completion.
- Instructor scopes by instructorId and ownership; backend authoritative. Mutations validated, revisions and status transitions handled. Use disposable test data, avoid seed mutations.

## 6. Dashboard fix and Part 11

### Dashboard decoding for admin and instructor

Owner previously reported "The server returned an unexpected response. Please try again", terminal:
    GET /api/v1/dashboard
    Error: INVALID_RESPONSE (model decode)

Occurs in client model decode after response; exact field NOT yet confirmed. Live payload was not obtained: agent shell network blocked, Swagger login succeeded but browser actions timed out, ADB access denied. Exact original field not established; owner subsequently confirmed the fix in the running app.

Dashboard changes:
- lib/features/management/model/remote_management.dart accepts finite JSON numbers / numeric strings, validates integer counts, allows explicit null rating.
- live_management_dashboard.dart renders null rating as N/A.
- networks/exception_handler/api_exception.dart adds fixed-schema ApiModelDecodeException; api_access.dart and api_log_interceptor.dart show "Invalid field: ..." in debug logs without raw values.
- test/management_api_test.dart adds two tests for numeric/null and safe diagnostics. The owner verified dashboard behavior.

The owner confirmed the dashboard fix on 29 Dec.

### Part 11 curriculum and media

11 operations used, 9 new unique method/path pairs: GET lesson list and GET lesson detail reused. Fresh lesson rev on PATCH, reorder sends full lessonIds list and verifies response; confirm deletions; serialize mutations, refresh before repeating ambiguous creates. Native picker, supported video/audio/image/PDF, streamed multipart field file; upload progress/cancel, refresh after uncertain result, 250 MiB client-side cap (not documented server limit), no OS background upload. HLS readiness is distinct from upload confirmation; WS media.processed triggers authoritative GET and detail screen polls while processing. Image thumbnail uses returned media path. No live destructive operations were done by agent.

Source and tests:
- lib/features/management/bloc/curriculum_cubits.dart
- lib/features/management/bloc/media_library_cubit.dart
- lib/features/management/model/teaching_content.dart
- lib/features/management/presentation/live_lesson_editor_screen.dart
- lib/features/management/presentation/live_lesson_manager_screen.dart
- lib/features/management/presentation/live_media_library_screen.dart
- lib/features/management/repository/teaching_repository.dart
- test/teaching_api_test.dart

Course editor, course detail, management navigation, dependency registration and ApiAccess also changed. See the checkpoint commit for the complete file list.

QA: instructor My Courses > course > Manage lessons > add/edit/reorder/delete article/video/audio/PDF, preview/duration. More > Media library or course workspace > upload tiny authorized files, check cancel/retry/HLS; edit course thumbnail. Admin equivalent. Student sees newly authored lessons when entitled. Use disposable draft/course/own files, not destructive edits to seed data. Use this path for future regression checks.

## 7. Remaining API work / priorities

The committed checkpoint covers 80 of 98 mapped REST operations. The working tree adds five instructor/admin quiz operations with authenticated device QA pending. Seven app-facing operations remain incomplete: five assignment management operations, Google Sign-In, and FCM registration pending backend confirmation and delivery QA. Six browser or diagnostics operations do not require native UI. Counts use unique HTTP methods and paths and include native HLS segment playback.

| Remaining category | Count | Order |
| --- | ---: | --- |
| GET /sync/pull | 0 | Integrated; owner verified |
| PUT /me/device | 1 | Android config built into APK; backend confirmation and delivery QA pending |
| Admin user management | 0 | Integrated; owner verified |
| Instructor quiz management | 0 | Implemented, authenticated device QA pending |
| Instructor assignment management and grading | 5 | Later |
| POST /auth/google | 1 | Optional/deferred |
| Payment gateway/result/mock | 3 | Browser/gateway handled, do not direct-call mock completion |
| Health/dev diagnostics | 3 | Test/infrastructure only, not learner UI |

### A. Offline Sync Pull

Live Swagger student login returned HTTP 200, GET /sync/pull limit 100 returned three HTTP 200 pages of 100/100/63 changes (hasMore true/true/false). All six entities observed: course, lesson, enrollment, progress, note, bookmark. Verified actual progress includes lessonId/positionSeconds/status/updatedAt; enrollment/bookmark include id/courseId. QA session ended with 204 logout.

- SyncPullPage/SyncChange models, CourseRepository.pullChanges session-bound. LearningLocalRepository stores six tables + cursor atomically in existing serialized secure-storage envelope, strips lesson content from generic index, preserves pending progress and merges confirmed progress by updatedAt. Explicit tombstones revoke identifiable cached articles/media. Single LearningSyncService flushes then pulls on login, socket ready/sync.changed, resume, 60s foreground retry. INVALID_CURSOR restarts once, cursor cycle guarded, logout clears data and rejects old-session writes. Cursor redacted in logs.
- Offline Explore, My Learning, featured courses, Wishlist and Notes use the local snapshot after the pull reaches its final page and a network error or timeout occurs. Membership/bookmarks/lesson count/progress from local rows, not stale course flags. Notes/wishlist read-only offline; progress is the only offline write queue; course detail/payments/assessments need connection. Offline ordering for newest/oldest may differ, and rating/student count snapshots are stale. Existing private media/article authorization expiry remains separate. Secure-storage JSON fit task dataset, not designed or benchmarked for huge catalogs: database migration recommended. Reset/entitlement edge cases need QA.
- QA: student login, watch three cursor pages (count may change), enable airplane mode, reopen Explore/My Learning/Wishlist/Notes and downloaded lessons; restore internet, verify pending progress flush, pull resumes, cross-device and logout isolation. Use this path to reproduce sync behavior during regression testing.

### B. FCM push and Firebase setup

Android registration is session-bound, permission-aware and follows Firebase token refresh. HTTP 204 confirms the registration request. A matching Firebase project is required on the client and server. See [Firebase setup](docs/FIREBASE_SETUP.md). FCM remains excluded from the completed count pending real delivery. iOS native notification setup and device QA are pending.

### C. Admin User Management

AdminUserRepository and AdminUserCubit use GET/POST /users and GET/PATCH/DELETE /users/{id}. List page/limit/q/role, create 201, detail/patch 200, delete 204; centralized ApiFeedback, confirmation, self-management protection. Live Users tab and More > Create user; directory/dashboard refresh after changes. Status is displayed, but no server active-status filter documented. No actual admin writes made by agent; contract tests exercise all 5 APIs, duplicate email and forbidden self-delete. QA: create a disposable user, search/filter, detail, duplicate email, edit name/role, deactivate/reactivate/delete only the new disposable account. Seed users must not be modified.

### D. Instructor assessment and grading

POST /courses/{id}/quizzes, PATCH/DELETE /quizzes/{id}, GET /quizzes/{id}/questions and GET /quizzes/{id}/results have live management screens and contract tests. Authenticated device QA is pending. The assignment operations remain POST /courses/{id}/assignments, PATCH/DELETE /assignments/{id}, GET /assignments/{id}/submissions and PUT /submissions/{id}/grade. Verify the schemas and permitted roles when implementing them. Student list and detail are already integrated.

### E. Optional Google Sign-In

POST /auth/google; needs valid ID token and Google/OAuth/Firebase config. Deferred by owner. Never fake provider login; existing email/password flow covers all roles.

## 8. Networking / reliability requirements

- Verify real documented request/response/status/error codes before integration. Success JSON success/data/meta; 204 no body; error success:false/error:{code,message,details,requestId}. Never infer success from UI/HTTP alone if server result not confirmed. For destructive live mutations test disposable authorized data only.
- Central Endpoints/ApiAccess/AuthInterceptor/ApiFeedback; no direct Dio in pages. Auth refresh separate client, bearer only LMS origin, TOKEN_EXPIRED refresh once, rotate credentials, revoke session/route on invalid token; never blindly retry mutation/checkout/multipart. Bind delayed ops via AuthInterceptor.sessionKey.
- Show server-specific message plus meaningful field validation only once; no duplicate generic toast and same error, no leaking auth error across login/register; keyboard stays while typing. Rate limit Retry-After, 402 pay, 403 deny, 404 authoritative remove, 409 revision/state conflict reload, 422 validation, 500/502 safe reads retry/backoff, 503 unavailable optional features. Never reveal which login credential exists.
- Existing boxed debug logs: method/path, HTTP status, timing, redacted request/response, error code, decode failure field. No credentials/PII/signed URL/raw token or arbitrary private strings; debug only, opt-out --dart-define=API_LOGS=false. Do not use raw print.
- Keep proper loading, empty, stale, error, retry, offline/pending and confirmation UI. Data identity, rev, paging from server. Native file validation, signed expiry, storage and user isolation. Never use fake metrics or data in live routes.

## 9. Quality / submission checklist

Working directory = learnora. Use Flutter 3.44.8 stable like CI. Run in PowerShell with access to the installed Flutter SDK and Pub cache. Full rebuild after native dependency change.

```powershell
git status -sb
flutter --version
flutter pub get
dart format lib test
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter run
```

Tests use mock adapters and no live destructive writes. Existing relevant tests: account_api_test.dart, auth_interceptor_test.dart, api_feedback_test.dart, api_log_interceptor_test.dart, auth_recovery_test.dart, course_api_test.dart, learning_local_repository_test.dart, media_download_repository_test.dart, student_activity_api_test.dart, admin_user_api_test.dart, student_assessment_api_test.dart, discussion_notification_api_test.dart, student_commerce_api_test.dart, management_api_test.dart and teaching_api_test.dart, plus role navigation/design/reliability/UI tests. Add focused regression tests for each slice. Formatting success is not analyzer/test success. Document exact results and failures; resolve infos (fatal in CI), do not suppress lints.

Final device QA:
- Sign in/restoration/logout for all three roles; device name/profile/edit/invalid credentials, session refresh/revoke, no stale errors or cross-account leakage.
- Student catalog/enroll/purchase, video/audio/PDF/article, resume/checkpoint and actual offline downloads, sync/reconnect/revoked access, wishlist/notes, quiz/assignment, discussion/notifs, certificate.
- Instructor/admin dashboards, course lifecycle and curriculum/media, admin user management, additional instructor assessment authoring when integrated. Verify server real state, not UI samples.
- Low bandwidth/offline, interrupt transfer, session switch, retry/revision conflict, expired media URL, empty/error, accessible navigation/no overflow. Test on connected real Android.
- Update README truthful status, setup/role matrix, design/architecture, known limitations, tested functionality, API/WS and CI. Current README status paragraph is stale.
- After approved commits, push integration branch, PR and green GitHub Actions, merge main. No forced push. Check final APK release signing/setup with owner; run flutter build apk --release after validation, install/test release, record version/path/checksum. No signing keys/APK in repository.
- Short Google Doc explaining business context, reliability/offline, BLoC architecture, API feedback/security, student and management features, performance, testing and limitations. Include GitHub link and run instructions, public APK Google Drive link. Owner approves public sharing; verify access. No claim of submission until real deliverables exist.

## 10. Copy-paste prompt for another AI account

> Open the existing Learnora Flutter repository. Read PROJECT_HANDOVER.md and AGENTS.md first, then docs/API_MAPPING.md, docs/API_INTEGRATION.md and relevant source. Inspect Git status/history and continue from the current files and priority, without deleting/reverting existing changes. This is the same app, not a new project. Preserve BLoC/Cubit, GetIt, Dio, typed models, current design and reusable widgets. Verify actual API contracts and responses, handle every relevant status/field error correctly, add focused tests and tell me the exact device testing path. Complete one priority at a time; I will run Flutter analyze/test and verify on my phone before approving a conventional commit. Do not push or merge without approval. If the current session ends, update PROJECT_HANDOVER.md with actual tested status, commit and blockers so another account can continue. Do not invent backend features, fake success, expose credentials or claim tests you did not execute.

## 11. Complete method/path inventory

Generated from docs/API_MAPPING.md and docs/API_INTEGRATION.md, adding existing auth calls and native HLS. Integrated means implementation exists, not proof of live E2E tests. Part 11, offline sync pull, admin users and the dashboard fix are in the owner-approved checkpoint.

| # | Method and path | Status |
| ---: | --- | --- |
| 1 | POST /auth/register | Integrated |
| 2 | POST /auth/login | Integrated |
| 3 | POST /auth/refresh | Integrated |
| 4 | POST /auth/logout | Integrated |
| 5 | POST /auth/logout-all | Integrated |
| 6 | GET /auth/sessions | Integrated |
| 7 | DELETE /auth/sessions/{id} | Integrated |
| 8 | POST /auth/forgot-password | Integrated |
| 9 | POST /auth/reset-password | Integrated |
| 10 | POST /auth/google | Pending |
| 11 | GET /me | Integrated |
| 12 | PATCH /me | Integrated |
| 13 | POST /me/password | Integrated |
| 14 | GET /notifications | Integrated |
| 15 | GET /notifications/unread-count | Integrated |
| 16 | POST /notifications/read-all | Integrated |
| 17 | POST /notifications/{id}/read | Integrated |
| 18 | PUT /me/device | Android config built into APK; backend confirmation and delivery QA pending |
| 19 | GET /courses | Integrated |
| 20 | GET /courses/{id} | Integrated |
| 21 | GET /courses/{id}/lessons | Integrated |
| 22 | GET /lessons/{id} | Integrated |
| 23 | POST /courses/{id}/enroll | Integrated |
| 24 | DELETE /courses/{id}/enroll | Integrated |
| 25 | GET /me/courses | Integrated |
| 26 | GET /courses/{id}/progress | Integrated |
| 27 | PUT /lessons/{id}/progress | Integrated |
| 28 | GET /lessons/{id}/playback | Integrated |
| 29 | GET /media/{id}/stream | Integrated |
| 30 | GET /media/{id}/hls/{file} | Integrated via native player |
| 31 | GET /notes | Integrated |
| 32 | POST /notes | Integrated |
| 33 | GET /notes/{id} | Integrated |
| 34 | PATCH /notes/{id} | Integrated |
| 35 | DELETE /notes/{id} | Integrated |
| 36 | PUT /courses/{id}/bookmark | Integrated |
| 37 | DELETE /courses/{id}/bookmark | Integrated |
| 38 | GET /me/bookmarks | Integrated |
| 39 | GET /courses/{id}/reviews | Integrated |
| 40 | PUT /courses/{id}/review | Integrated |
| 41 | DELETE /reviews/{id} | Integrated |
| 42 | GET /courses/{id}/messages | Integrated |
| 43 | POST /courses/{id}/messages | Integrated |
| 44 | DELETE /messages/{id} | Integrated |
| 45 | POST /courses/{id}/certificate | Integrated |
| 46 | GET /me/certificates | Integrated |
| 47 | GET /certificates/{id}/pdf | Integrated |
| 48 | GET /certificates/verify/{serial} | Integrated |
| 49 | GET /courses/{id}/quizzes | Integrated |
| 50 | GET /quizzes/{id} | Integrated |
| 51 | POST /quizzes/{id}/attempts | Integrated |
| 52 | GET /attempts/{id} | Integrated |
| 53 | PUT /attempts/{id}/answers | Integrated |
| 54 | POST /attempts/{id}/submit | Integrated |
| 55 | GET /courses/{id}/assignments | Integrated |
| 56 | GET /assignments/{id} | Integrated |
| 57 | POST /assignments/{id}/submission | Integrated |
| 58 | GET /assignments/{id}/submissions | Pending |
| 59 | PUT /submissions/{id}/grade | Pending |
| 60 | POST /courses/{id}/checkout | Integrated |
| 61 | GET /orders/{id} | Integrated |
| 62 | GET /me/orders | Integrated |
| 63 | GET /payments/result | Not native app requirement |
| 64 | GET /payments/mock/{id} | Not native app requirement |
| 65 | POST /payments/mock/{id} | Not native app requirement |
| 66 | GET /dashboard | Integrated; decode fix owner-verified |
| 67 | GET /courses/{id}/students | Integrated |
| 68 | POST /courses | Integrated |
| 69 | PATCH /courses/{id} | Integrated |
| 70 | DELETE /courses/{id} | Integrated |
| 71 | PUT /courses/{id}/status | Integrated |
| 72 | POST /courses/{id}/lessons | Integrated in Part 11 |
| 73 | PUT /courses/{id}/lessons/order | Integrated in Part 11 |
| 74 | PATCH /lessons/{id} | Integrated in Part 11 |
| 75 | DELETE /lessons/{id} | Integrated in Part 11 |
| 76 | POST /media | Integrated in Part 11 |
| 77 | GET /media | Integrated in Part 11 |
| 78 | GET /media/{id} | Integrated in Part 11 |
| 79 | DELETE /media/{id} | Integrated in Part 11 |
| 80 | POST /media/{id}/hls | Integrated in Part 11 |
| 81 | POST /courses/{id}/quizzes | Implemented; authenticated QA pending |
| 82 | PATCH /quizzes/{id} | Implemented; authenticated QA pending |
| 83 | DELETE /quizzes/{id} | Implemented; authenticated QA pending |
| 84 | GET /quizzes/{id}/questions | Implemented; authenticated QA pending |
| 85 | GET /quizzes/{id}/results | Implemented; authenticated QA pending |
| 86 | POST /courses/{id}/assignments | Pending |
| 87 | PATCH /assignments/{id} | Pending |
| 88 | DELETE /assignments/{id} | Pending |
| 89 | GET /users | Integrated; owner verified |
| 90 | POST /users | Integrated; owner verified |
| 91 | GET /users/{id} | Integrated; owner verified |
| 92 | PATCH /users/{id} | Integrated; owner verified |
| 93 | DELETE /users/{id} | Integrated; owner verified |
| 94 | POST /sync/push | Integrated |
| 95 | GET /sync/pull | Integrated; live API and owner verification |
| 96 | GET /health | Not native app requirement |
| 97 | GET /dev/errors/{status} | Not native app requirement |
| 98 | GET /dev/slow | Not native app requirement |

**Quality at committed checkpoint `d696712`:** Dart formatting, Flutter analysis, all 139 tests and Git whitespace checks passed. The owner verified that implementation and approved the local commit.
