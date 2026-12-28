# Reliability UI and final polish

The UI phase is designed around actual state, not simulated success.

## Available behavior now

- Login distinguishes network failure, timeout, rate limit, server failure and permission denial. The existing login request must be retried explicitly.
- A cached student session restored after a connection failure is marked **not verified**. Check again performs the existing profile/session verification request. While it runs the student workspace stays mounted. A rejected profile clears cached authentication; instructor/admin still require online verification. The cached session does not grant offline media access.
- Role tabs mount on first visit, preserve visited state and disable hidden focus/animations. The dock uses bounded width, accessible labels and reduced-motion preferences.
- Route-local draft guards warn before discarding quiz answers, notes, assignments, discussions, curriculum edits, review forms and profile edits. This is not durable storage. Forced session invalidation still dismisses protected routes.
- Shared detail-page layout keeps small forms mounted and supports keyboard dismissal; recovery guidance is available in Help.
- Empty lists/search results, sample failed downloads and sample pending orders use the new reusable recovery primitives.

## Reusable state contract for integration

RecoverableContent supports initial skeleton loading, ready, refresh with existing data, cached-offline, offline without cache, error with/without cache, empty and no-results UI. ReliabilityBanner supports refresh/reconnect, sync queued/confirmed/failed, download failure/storage full, unavailable lessons, pending payments, interrupted/expired quizzes, chat reconnect, buffering and session verification. The callers must supply genuine state and contextual message; the widgets neither simulate success nor execute a retry automatically. Existing child widget state is retained during recoverable refresh/failure.

## What remains for API integration

The learning data is still sample data. There is no persistent learning database, real downloads/storage inspection, live connectivity monitor, resumable transfers, media playback, mutation queue, actual quiz timer, payment confirmation or WebSocket connection. These states must be wired to repository/player/queue/server events rather than timers or fabricated successes. Before shipping, test reconnect, restart, revoked session, interrupted downloads and payment/quiz recovery on real devices.

## Verification

Run dart format --output=none --set-exit-if-changed lib test, flutter analyze, flutter test, flutter run. Added tests cover cached restore/recheck and management offline denial, authoritative rejection, loading/empty/retry states, cached widget preservation and the draft exit dialog. The GitHub quality workflow checks formatting, analysis and tests on feature branches and main PRs; remote CI is unverified until pushed.
