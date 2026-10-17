# Module 4 — Bidding & Proposal Management (Flutter)

Workers browse open jobs and send proposals; customers review, compare and accept one. All screens use the **existing** backend on port 5000 through the existing authenticated `AuthService` client. No backend files were changed for this work.

## API used (unchanged)

| Method | Endpoint | Screen(s) |
| --- | --- | --- |
| GET | `/api/jobs?q=&category=&city=&page=` | Available Jobs (worker; server returns open jobs only) |
| GET | `/api/jobs/:id` | Worker job details, Worker Proposals header |
| POST | `/api/bids` `{jobId, amount, proposal, estimatedDays?}` | Make your offer |
| GET | `/api/bids/mine` | My Proposals, duplicate-proposal check on job details |
| GET | `/api/bids/job/:jobId` | Worker Proposals (customer) |
| PUT | `/api/bids/:id/accept` | Confirm & Assign Job |
| PUT | `/api/bids/:id/reject` | Proposal details ⋮ → Decline proposal |

Code: `lib/services/bid_service.dart`, `lib/models/proposal.dart`, `lib/screens/bidding/`.

## Screens

Worker: Available Jobs (search, For You / my category / Nearby chips, load more) · Filter Jobs · Job Details · Make your offer · Proposal submitted! · My Proposals (All / Pending / Accepted / Not Selected) · Proposal Details (pending) · Your proposal was accepted! · Proposal not selected.

Customer: Worker Proposals (sort menu; empty state) · Proposal Details · Compare Proposals · Confirm Your Selection (review checkbox required) · Worker assigned!

Entry points: worker bottom nav (Find Jobs / Proposals / My Jobs / Profile); customer Job Details → "Worker Proposals" card.

## Reference elements not implemented (no backend support)

- Estimated time is stored as **whole days** (`estimatedDays`), so "2 hours" is shown as days or "To be discussed".
- "When can you start?", Save Draft, Withdraw Proposal, bookmark, and the budget slider / preferred-area / nearest-first filters have no endpoint or field.
- Worker years of experience is not populated on bids; cards show rating and completed jobs instead.
- "Highest budget" sorting orders the jobs already loaded (budgets are free text on the server).
- Accepting a bid does not send a notification; the confirmation copy says what the server actually does (job → In Progress, other proposals → not selected).

## Tests

`test/module45_test.dart` renders every screen at 360 / 393 / 412 dp and 1× / 2× text with no overflow, and verifies: proposal payload, validation before submit, a failed submission keeps the entered text, assignment requires the review checkbox and calls accept with the right bid.
