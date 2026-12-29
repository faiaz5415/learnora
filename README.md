# Learnora

Learnora is a Flutter learning platform built for the Borno Code developer task. It helps learners on mobile connections continue studying through interruptions and gives instructors and administrators tools to manage courses, assessments, and accounts.

## What you can do

| Role | Available workflows |
| --- | --- |
| Student | Browse courses, enroll or check out, play lessons, save eligible lessons for offline use, and resume progress. Take quizzes, submit assignments, keep notes and bookmarks, join course discussions, and view certificates and payment history. |
| Instructor | Manage owned courses, curriculum, and media. View the learner roster, author quizzes, and review quiz results. |
| Administrator | View management metrics and manage users, courses, curriculum, media, and quizzes. |

With a synced snapshot, students can browse saved catalog, enrollment, bookmark, and note data offline. Authorized downloads remain available within their access window, and lesson progress queues safely for retry. Notes and bookmarks are read-only offline. The server confirms payments, enrollment, and certificate eligibility.

## Run locally

Use **Flutter 3.44.8 stable**, the version pinned in CI. Install the Android SDK and use an Android emulator or physical device. For iOS development, use macOS with Xcode and an iOS 15 or newer target.

```bash
git clone https://github.com/faiaz5415/learnora.git
cd learnora
git switch feat/api-integration
flutter pub get
flutter run
```

The current submission implementation is on `feat/api-integration`. The default app entry point is `lib/main.dart`. Sign in with a test account for the role you want to review. Use the documented test accounts where available and keep credentials outside the repository. [Borno Code API reference](https://jobs-task-api.bornocode.com/docs)

### Review the main flows

- **Student** — Open Explore, enroll in an eligible course, and play a lesson. Download eligible content, go offline, reopen the saved lesson, and reconnect to sync queued progress.
- **Instructor** — Open My Courses, select an owned course, then open Manage lessons or Manage quizzes. Use a disposable course or quiz for write tests.
- **Administrator** — Open Users to review directory and account actions, or Courses to review course oversight. Use a disposable account for write tests.

### Configuration

REST and WebSocket endpoints can be overridden with `--dart-define=API_BASE_URL=...` and `--dart-define=WS_URL=...`.

Android push is optional for local builds. Place the Firebase Android client config for `com.faiaz.learnora` at `android/app/google-services.json` and configure the backend to use the same Firebase project to test delivery. In-app notifications use REST and WebSocket events. [Firebase setup](docs/FIREBASE_SETUP.md)

## Implementation

- **Feature-first Flutter architecture.** BLoC/Cubit manages screen state, GetIt wires dependencies, and typed repositories connect the UI to Dio and local storage.
- **Session and API boundaries.** The application uses server-assigned roles, secure credential storage, centralized response feedback, and session-bound background operations.
- **Offline learning.** Session-scoped caches and cursor-based sync provide saved views. Queued progress and authorized media downloads have distinct retry and access rules.
- **Recoverable UI.** Loading, empty, error, cached, offline, and pending states communicate what happened and what the user can do next.

[Architecture notes](docs/ARCHITECTURE.md) · [API mapping](docs/API_MAPPING.md) · [Integration and QA status](docs/API_INTEGRATION.md)

## Verification and limits

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter build apk --debug
```

The submission checkpoint passed formatting, analysis, 145 automated tests, and an Android debug build with the local Firebase client configuration. The suite covers session behavior, API contracts, offline storage, and widget flows. Authenticated quiz-management QA on a device and backend-to-device push delivery still require end-to-end verification. Instructor assignment authoring and grading, Google Sign-In, and iOS push setup remain pending.

GitHub Actions runs formatting, analysis, and tests on feature branch pushes and pull requests to `main`. Firebase config, signing material, and APKs stay out of Git. [CI workflow](.github/workflows/flutter_ci.yml)
