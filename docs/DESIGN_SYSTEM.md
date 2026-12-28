# Design system

Reference: the final Muse Learnora design imported into Figma. The 390 × 844 reference is a design baseline, not a fixed device size.

- `AppColors`: indigo student, teal instructor, plum admin; consistent semantic status colors.
- `AppSizes`: 4-point spacing scale, 20dp page padding, 16dp cards, 14dp buttons, 12dp inputs, 26dp floating dock radius and 14dp inset. Use flexible layouts and minimum 48dp targets.
- `TextFontStyle`: Inter typography hierarchy, platform fallback for Bengali, ScreenUtil with system font scaling retained. Regular font is bundled; additional weights are not currently bundled.
- `CustomTheme`: shared Material 3 light theme, card/input/button/dialog/sheet styling. Dark mode is not in the present design scope.
- Shared widgets: `CustomButton`, `CustomTextField`, `AppCard`, `SectionHeader`, `StatusBanner`, `StatusChip`, `SkeletonCard`, and `StateView` (empty/error/no-connection presentation). Labels and callbacks are passed from feature UI; data and business logic remain in BLoC/repositories.
- Assets: local SVG mark, original eight covers, outline icons, Inter font and license; see `assets/README.md`. SVG rendering will be connected when the screen implementation needs it.

## Development preview

From the project directory:

```sh
flutter pub get
flutter run -t lib/design_system_preview.dart
```

The preview is a separate local target, not the release entry point, and makes no API requests. All sample labels and actions are illustrative only. Run the actual application normally with `flutter run` (or `flutter run -t lib/main.dart`).

Check the component preview on small phones and larger text sizes before implementing authentication and role navigation. The remaining Figma reliability states will use these same shared components.
