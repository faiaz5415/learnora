# Learnora

Offline-first mobile education platform for Borno Code's Flutter developer task.

## Status

Foundation: app constants/theme, ScreenUtil, GetIt, Dio response parsing, auth models/API/repository, AuthBloc and temporary role-gated screens. Protected requests now have an origin-restricted bearer interceptor, single-flight token rotation and session invalidation. The final Muse UI, persistent learning database, download engine and non-auth features are **not yet implemented**. No APK or test pass has been claimed.

## Bootstrap on the developer's machine

Android and iOS project files and dependency lockfile have been generated. Run these commands in a normal PowerShell terminal, in this directory:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

The default widget test has been replaced. Android INTERNET permission and Learnora label are set. Verify device-specific secure storage behavior and use the actual device name in the login request. Mock tests cover concurrent token refresh, forbidden and revoked sessions, and external-origin blocking.

Use the documented demo accounts at https://jobs-task-api.bornocode.com/docs for testing; never embed passwords or tokens into the source. The API and WebSocket base URLs are configurable with `--dart-define=API_BASE_URL=...` and `--dart-define=WS_URL=...`.

## Architecture

- `lib/constants/` — brand, theme, colors, text styles (maintain user's existing project conventions)
- `lib/common_widgets/` — reusable components
- `lib/helpers/` — GetIt DI, UI helpers, shared navigation utilities
- `lib/networks/` — Endpoints, Dio, response parsing, error handling
- `lib/features/<feature>/` — model, data/API, repository, bloc, presentation/widgets
- `test/` — models, BLoC, services and widget tests

See [API mapping](docs/API_MAPPING.md) and [architecture roadmap](docs/ARCHITECTURE.md).

## Git workflow

Keep `main` stable. Use short-lived feature branches (e.g. `feat/auth-session`, `feat/course-catalog`, `feat/offline-sync`). Commit small working changes; use conventional commit messages. Commit `pubspec.lock` for this application, but never access tokens, signing keystores, generated caches or APKs. Add CI for formatting, analysis and tests once the project builds. Publish the repo and share the release APK only after verification.
