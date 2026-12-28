# Admin UI

Part 6 replaces the read-only placeholders with the server-role-gated admin workspace. It uses the existing plum accent and shared account, role navigation and management components.

- Dashboard: documented course/student/enrollment/revenue, completion, rating and grading metrics, seven-day enrollment/revenue chart with a view toggle, attention indicators and top courses. All metrics are sample data, not real analytics; unavailable total-user/new-user statistics are not invented.
- User directory: sample accounts plus the actual signed-in account, name/email search, independent role and active-status filters, user details, create-user form, name/role edit previews, deactivation/reactivation and typed deletion confirmation. The actual signed-in account is protected by ID and email. The preview never changes its role or any server records.
- Course oversight: searchable course list, status filter, course detail, available sample course pricing/rating, learner roster, shared course editor in the admin accent, review-only publication/status change and typed deletion confirmation.
- Admin notifications and More link to the same shared account experience.

The server remains authoritative for role, ownership and all writes. The forms show review-only draft outcomes, never real success, and do not create users, alter permissions, publish courses or delete records. Dummy passwords are not sent or stored. Course creation and other operations require API permissions to be verified during integration.

Verify with flutter analyze, flutter test, then flutter run. Sign in as admin; Dashboard > Courses, Users search and filter, another sample user > Change role / Delete user, own account (sensitive actions absent), Courses > course detail > proposed status, learner roster and edit form. Confirm Student/Instructor still navigate correctly.
