# Module 5 — Job Tracking & Communication (Flutter, backend-integrated)

All 12 screens now read and write the central Express API on port 5000 (MongoDB is the source of truth). The earlier in-memory demo layer was removed; tests use an in-memory fake (`test/support/fake_tracking_repository.dart`).

## Lifecycle (official backend behaviour)

`open` → **`active`** (customer accepts a proposal: worker assigned, work in progress) → **`completed`** (only the owning customer, `PATCH /api/jobs/:id/complete`).

There is no backend step for a worker to "start work" or "submit completion" (decision: keep the official flow). The worker screens therefore:

- **05 Job Status** shows the real status and what happens next.
- **09 Finish this job** sends a real completion *message* into the job conversation. The job stays active until the customer confirms.

## Screens → API

| # | Screen | Data |
| --- | --- | --- |
| 01 | My Active Jobs (customer) | `GET /jobs?status=active` + `?status=completed` (50 each) |
| 02 | Track Job | `GET /jobs/:id` (assigned worker, accepted proposal) |
| 03 | My Assigned Jobs (worker) | `GET /bids/mine` (accepted) + `GET /jobs/:id` |
| 04 | Assigned Job Details | `GET /jobs/:id` |
| 05 | Job Status (worker) | read-only status |
| 06 | Notifications | `GET /notifications`, `PUT /notifications/read` |
| 07 | Messages Inbox | `GET /messages/conversations` |
| 08 | Job Conversation | `GET`/`POST /messages/conversations/:id`; opened with `POST /messages/conversations {participantId, jobId}` |
| 09 | Finish this job (worker) | sends a message (above) |
| 10 | Confirm Job Completion | `PATCH /jobs/:id/complete` |
| 11 | Job Completed | `GET /jobs/:id` |
| 12 | Job History & Activity | jobs above; events from saved timestamps (posted = job `createdAt`, assigned = accepted proposal `updatedAt`, completed = job `updatedAt` when completed) |

Live updates: `lib/services/realtime_service.dart` connects to the existing Socket.IO server (Bearer token on mobile, cookie on web) and refetches from the API on `message:*`, `notification:created`, `job:status` and `bid:*`, and after reconnecting.

## Backend changes made (approved)

- **Root-cause fix for web/mobile data mismatch** (`middlewares/auth.js`, `services/socket.js`): sessions are re-checked against the database on every request and socket connection. Tokens for deleted accounts get `401`; suspended accounts get `403`. See "Sync root cause" below.
- **Notifications** (`services/realtime.js` `notifySafely`, `controllers/bid.js`, `controllers/job.js`): records for proposal received, proposal accepted / not selected, and job completed. A notification failure never fails the request.
- **Messaging authorisation** (`controllers/message.js`): the owning customer can now open a conversation with the worker *assigned* to the job (previously only the worker could start it, which blocked "Message Worker").
- **Duplicate completion** (`controllers/job.js`): completion is a conditional update (`status: 'active'` → `completed`), so repeated or concurrent confirmations cannot complete twice.
- `npm test` now uses `node --test "test/*.test.js"` (the old form fails on Node 24).

## Sync root cause

A job created at 06:04 UTC on 17 Oct 2026 belonged to user id `6aca3983…`, which no longer exists in `users` (2 such orphaned jobs found). `checkAuth` previously verified only the JWT signature, so a browser holding a 7-day cookie for a removed account kept creating and listing jobs under that id. Mobile, signing in to the current account, correctly saw only that account's jobs. Web and mobile use the same API and database; the mismatch was the identity, not the transport. The 2 orphaned jobs were left untouched.

## Remaining gaps

- Notifications have no job reference or per-item read endpoint; a tap opens the relevant list, and only "mark all read" changes read state.
- Customer notification links use `href: '/dashboard'`. The web route was not available to verify.
- There is no cancelled-job record (deleting an open job removes it), so the "Cancelled" history filter is usually empty.
