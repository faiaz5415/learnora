# Role navigation and core learning UI

The normal app uses the authenticated user's server-assigned role to select a workspace. Student (5 tabs), instructor (4 tabs), and admin (4 tabs) share a floating dock with their own accents. A role navigation Cubit owns the active index; IndexedStack keeps tab state, and a session invalidation dismisses pushed detail routes. The navigation UI never grants API permissions.

## This UI increment

- Student: Home and resume card, My Learning with filters, Explore with search/category/level/sort, public/enrolled course detail, sample curriculum, lesson presentation, checkout, Downloads and storage/detail, More, profile, notifications and help.
- Instructor/admin: role-appropriate main tabs and dashboards, course listings, instructor assessment queue and admin user directory, plus read-only detail routes. Full create/edit, learner roster, grading and user operations follow in dedicated UI tasks.
- The existing sign-in and sign-out continue to use the auth foundation. Non-auth feature data is explicitly labeled as sample data and not a real enrollment, downloaded file, payment, or permission. No APIs or real media/payment operations were added in this increment.

Run `flutter run` and sign in using the documented test account for each role. No separate preview target is needed. Run `flutter analyze` and `flutter test` before committing.
