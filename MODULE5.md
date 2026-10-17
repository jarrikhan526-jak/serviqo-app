# Module 5 — Job Tracking & Communication (Flutter, frontend only)

**The Module 5 backend does not exist yet.** All 12 screens are implemented in Flutter with **clearly labelled sample data held in memory** for the current app session. No Module 5 screen calls the API, and no endpoints were invented. Every screen shows a "Preview with sample data" notice; demo actions never claim that anything was saved, sent or delivered.

## Architecture

- `lib/demo/job_tracking_demo.dart` — `JobTrackingRepository` (interface) and `DemoJobTrackingRepository` (in-memory, per role, ~450 ms simulated latency, `failNextAction` hook for error states).
- Screens depend only on the interface (`trackingFor(...)` in `lib/screens/tracking/tracking_widgets.dart`), so a real implementation can replace the demo without widget changes.
- Customer and worker see different seeds so each role's flow can be demonstrated end to end.

## Screens

| # | Screen | Route | Role |
| --- | --- | --- | --- |
| 01 | My Active Jobs | `/tracking/active` | Customer |
| 02 | Track Job | `/tracking/job` | Customer |
| 03 | My Assigned Jobs | `/work/assigned` | Worker (bottom nav "My Jobs") |
| 04 | Assigned Job Details | `/work/assigned/detail` | Worker |
| 05 | Update Job Status *(no reference image; designed from the system)* | `/work/assigned/status` | Worker |
| 06 | Notifications | `/notifications` | Both |
| 07 | Messages Inbox | `/messages` | Both (customer bottom nav "Messages") |
| 08 | Job Conversation | `/messages/conversation` | Both |
| 09 | Mark Job as Completed | `/work/assigned/complete` | Worker |
| 10 | Confirm Job Completion | `/tracking/confirm` | Customer |
| 11 | Job Completed Successfully | `/tracking/completed` | Customer |
| 12 | Job History & Activity | `/tracking/history` | Customer |

Lifecycle rules enforced in the demo: Assigned → (worker starts) In Progress → (worker submits completion) In Progress + "Completion Sent" → (customer confirms) Completed. Worker submission never completes a job; "I need to discuss an issue" opens the conversation and leaves the job In Progress. No payment, earnings, ratings or read receipts are shown.

## TODO — backend work required before connecting Module 5

1. Job lifecycle endpoints: start work (assigned worker), submit completion update (note + checklist), customer confirm completion. Today only `PATCH /api/jobs/:id/complete` exists, which completes immediately without a worker submission step.
2. Activity events per job (posted, assigned, started, completion submitted, confirmed, cancelled) with timestamps.
3. Notifications feed with read / mark-all-read state, and delivery (push or polling).
4. Conversations and messages per job between the customer and the assigned worker (the existing `/api/messages` routes and models should be reviewed against these screens).
5. A cancelled-job record (job deletion currently removes the job entirely).

Then implement `JobTrackingRepository` against the API and return it from `trackingFor`.

## Tests

`test/module45_test.dart` renders all 12 screens at 360 / 393 / 412 dp and 1× / 2× text, and verifies: start work → submit completion (with a simulated failure that keeps the entered text), customer confirmation vs. the issue path, local send with failure + retry, notification filters and mark-all-read, history filters.
