# Student assessments and activity UI

This increment is accessible from the existing signed-in Student app (Home, More, enrolled course and lesson detail).

- Assessments: course-filtered lists, local practice quiz, question navigation, answer review and practice result, assignment instructions, editable text draft and sample graded feedback.
- Learning activity: course-level progress derived from fixtures, searchable timestamped notes with create/edit/remove in route-scoped memory, course discussion preview, wishlist, certificate eligibility and visibly invalid certificate preview.
- Payment: filterable sample order history and detail states (paid, pending, failed, cancelled).
- Lesson: links to notes, discussion and assessments; responsive fullscreen preview; completion and download buttons disabled until the actual integration.
- Shared account: settings and profile edit forms, with unavailable service operations disabled. No real preference or profile updates.

All data here is explicitly marked as samples. No official quiz attempt, assignment submission, payment, certificate, message, bookmark or progress mutation occurs. Quiz/notes drafts are in memory only, not durable; official quiz needs server time and answer acknowledgements. Assignment submission and file attachment remain disabled until backend validation. Notes persistence, sync, WebSocket messaging, bookmark mutations, certificate/PDF issuance and payment recovery are API-phase work.

Run flutter analyze, flutter test and flutter run. Sign in as student, then visit More > Assessments, Learning progress, My notes, Wishlist, Certificates and Payment history. Test notes from a lesson and discussion from an enrolled course.
