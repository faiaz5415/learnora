# Instructor UI

Part 5 extends the server-role-gated instructor workspace, using the existing course list, dashboard, assessments dock and More tab.

- Course cards open a dedicated teal course workspace. Create/edit forms and course status affordances are available; curriculum drafts support local add, edit, delete and accessible move-up/down actions.
- Course learner roster supports name/email and completion filters, with sample progress.
- Assessments support course and type/status filtering, quiz/assignment draft editors, draft questions and correct-option selection, sample quiz results, submission filters and grading validation.
- Course discussion and media library expose clearly marked sample messages and processing states. Instructor dashboard links to activity and More links to authoring and media.
- Existing shared profile, account settings, notifications and sign-out remain available. Admin course details retain their separate read-only flow for Part 6.

All non-auth data is simulated. No course changes, uploaded files, enrollment actions, quiz authoring, grading, or discussion messages are sent to the backend. Local curriculum edits stay only on the open page. Real ownership enforcement remains a backend concern. Course and assessment editors are form previews, not persistent drafts.

Verification: flutter analyze and flutter test. Run the app, sign in as instructor, use My Courses > Flutter Foundations > Manage lessons / Learners / Assessments / Discussion. Check Assessments > Build a profile screen > Submissions > learner > Review grade draft, and More > Media library. Student and admin role gates should still work.
