# Learnora

Offline-first mobile education platform for Borno Code's Flutter developer task.

## Status

Implemented: shared design system, authentication UI and real login/session restoration, role-based navigation, student learning/catalog/course/lesson/download UI, student assessments and activity UI (practice quiz, assignments, notes, progress, discussion, wishlist, certificates and payment history), shared profile/settings screens, complete instructor UI (course workspace and authoring forms, curriculum drafts, learner roster, assessments, grading and media), and complete admin UI (documented dashboard metrics, searchable user/course directories, account management previews, course oversight and confirmation flows). Non-auth screens currently use explicitly marked sample data. Persistent learning storage, media playback, checkout, sync, and remaining role workflows will be implemented in later stages. UI reliability includes typed recovery states, cached-session verification feedback, draft exit protection and lazy role tabs. No release APK has been produced yet.

## Bootstrap on the developer's machine

Android and iOS project files and dependency lockfile have been generated. Run these commands in a normal PowerShell terminal, in this directory:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter run
```

The default widget test has been replaced. Android INTERNET permission and Learnora label are set. Verify device-specific secure storage behavior and use the actual device name in the login request. Mock tests cover concurrent token refresh, forbidden and revoked sessions, and external-origin blocking.

Use the documented demo accounts at https://jobs-task-api.bornocode.com/docs for testing; never embed passwords or tokens into the source. The API and WebSocket base URLs are configurable with `--dart-define=API_BASE_URL=...` and `--dart-define=WS_URL=...`.

## Architecture

- `lib/constants/` â€” brand, theme, colors, text styles (maintain user's existing project conventions)
- `lib/common_widgets/` â€” reusable components
- `lib/helpers/` â€” GetIt DI, UI helpers, shared navigation utilities
- `lib/networks/` â€” Endpoints, Dio, response parsing, error handling
- `lib/features/<feature>/` â€” model, data/API, repository, bloc, presentation/widgets
- `test/` â€” models, BLoC, services and widget tests

See [API mapping](docs/API_MAPPING.md) and [architecture roadmap](docs/ARCHITECTURE.md).

## Quality checks before every push

Use the same Flutter SDK version as the GitHub Actions workflow (see
[flutter_ci.yml](.github/workflows/flutter_ci.yml)). Run these commands from the
project root and resolve every failure before committing:

```powershell
dart format lib test
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
```

Do not merge a pull request while CI is failing. A successful device run does
not replace static analysis or tests. If GitHub reports a failure, inspect
the failing job step and fix the source rather than disabling quality checks.

## Git workflow

Keep `main` stable. Use `feat/ui-implementation` for the UI phase and `feat/api-integration` for the subsequent API phase. Commit small working changes; use conventional commit messages. Commit `pubspec.lock` for this application, but never access tokens, signing keystores, generated caches or APKs. GitHub Actions runs formatting, analysis and tests on feature branch pushes and pull requests to main. Publish the repo and share the release APK only after verification.
