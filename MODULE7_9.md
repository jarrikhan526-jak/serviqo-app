# Module 7 — Mobile Dashboards · Module 9 — Recruiter AI (Flutter)

## Module 7

After sign-in, `/home` opens a role dashboard. Module 1's `HomeScreen` file is unchanged.

- **Customer** (`CustomerDashboardScreen`): Post a Job, counts (open requests, active jobs, unread messages), active jobs, recent requests, an entry to recommended workers for the newest open request, and job history. Bottom nav: Home · My Jobs · Messages · Profile.
- **Worker** (`WorkerDashboardScreen`): `GET /api/worker/dashboard` stats (pending proposals, active, completed), verification status (CNIC approved / under review / needs changes), rating, active assigned jobs, newest open jobs, messages. Bottom nav: Home · Find Jobs · Proposals · My Jobs · Profile (`/worker/profile`).

Admin (Module 8) features are not in Flutter. Payments (Module 6) are not presented.

## Module 9

Flow: Flutter → `GET /api/jobs/:id/recommendations` (Express, :5000; customer must own the open job) → Python FastAPI `POST /v1/recommendations` (:8001) → Gemini requirement extraction + Gemini embeddings → deterministic weighted ranking → Express keeps only ids of active, verified, CNIC-verified workers from MongoDB.

- **Screen** `RecommendationsScreen` (`/jobs/recommendations`, opened from Job Details for open jobs, or from the dashboard): the customer starts the analysis explicitly. Results show skills identified, real profile fields only (experience, rating/reviews or "No reviews yet", completed jobs, hourly rate, skills), "Why this worker" reasons from the service, and the score labelled "Relevance score N / 100" (relative ranking, not a probability). Actions: View Profile (`GET /api/workers/:id`), Message (allowed for verified workers on open jobs), and helpful / not helpful feedback (`PUT …/recommendations/feedback`).
- **Failure handling:** service down → 502 message with Try Again; missing key → 503; empty pool → "No matching workers yet". Nothing is invented.
- **Agentic scope (accurate description):** a fixed pipeline. Gemini analyses the request (structured output) and embeds skills; ranking and eligibility are deterministic code. There is no autonomous tool-calling loop.

### Running the AI service

```powershell
python -m venv backend\ai_service\.venv            # Python 3.13.15 used here
backend\ai_service\.venv\Scripts\python.exe -m pip install -r backend\ai_service\requirements.txt
cd backend; npm run ai:dev                        # http://127.0.0.1:8001
```

`GEMINI_API_KEY` is read server-side from `backend\.env`; it is never sent to Flutter.

## Tests

- `flutter test` — 50 pass (dashboards, recommendations, Module 5 screens: render at 360/393/412 dp × 1×/2× text, plus flows).
- `SERVIQO_LIVE=1 SERVIQO_QA_FILE=<qa.json> flutter test test/live_api_test.dart` — opt-in live test of the real Flutter services against the running backend, Socket.IO and Gemini.
- `cd backend; npm test` — 41 pass. Python: `backend\ai_service\.venv\Scripts\python.exe -m pytest backend\ai_service\tests -q` (run from the repo root) — 6 pass.
