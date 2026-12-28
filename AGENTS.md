# Learnora development conventions

- UI/UX first; API integration later. Keep the existing working authentication foundation intact and do not invent backend features.
- Build screens into the main application flow (`lib/main.dart`); no separate preview entry points. Use test-only fixtures for widget tests and explicit pending-integration states where APIs are not connected.
- Follow the existing feature-first structure: `lib/constants`, `common_widgets`, `helpers`, `networks`, and `features/<name>/{model,data,repository,bloc,presentation}`. Use BLoC/Cubit, GetIt and Dio; no Riverpod or unnecessary architectural migration.
- Follow the Muse/Figma design system using `AppColors`, `TextFontStyle`, `AppSizes`, `CustomTheme` and `UIHelper`. Use ScreenUtil where appropriate, flexible layouts, system text scaling and 48dp minimum touch targets.
- Prefer focused reusable widgets, typed models, const constructors and explicit loading, empty, error, cached, offline and pending states. Keep business logic out of UI. Use server-assigned roles, never a release role switcher.
- Installed skills supplement these conventions; do not publish vendored instructions until their redistribution terms are verified.
- Run Dart formatting, Flutter analysis and tests before feature commits. Use feature branches and conventional commits; never commit build output, credentials or tokens.

- During API integration, verify each operation's documented and observed HTTP status, error code, response envelope and success/error UI. Use centralized ApiFeedback; show server validation field errors and meaningful retry states. Never infer which credential was wrong, claim email delivery from HTTP 204, or claim server success for an offline/local-only write.
