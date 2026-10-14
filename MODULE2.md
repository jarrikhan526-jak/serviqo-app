# Module 2 — Worker Profile & Service Category Management

The eight designs in `assets/mockups/module2_mockup_screens.jpeg` are implemented through a six-step worker setup wizard, a saved-profile preview, and a ratings/reviews screen. The existing Serviqo theme and shared controls are reused. The same Inter font variants are bundled, with their OFL license, to support offline rendering.

## Implemented scope

| Requirement | Frontend behavior |
| --- | --- |
| FE-1 | Edit name, optional email, city/service area, address and professional bio; select/upload a profile photo. Verified phone is displayed read-only because the worker update API does not support phone changes. |
| FE-2 | Category grid based on the mockup, multiple skill chips, custom skills/specialization, optional hourly rate. Existing custom categories and skills are preserved. |
| FE-3 | Save numeric years of experience; add captioned portfolio images, view the gallery, and confirm image deletion. |
| FE-4 | Load real customer review cards, dates and photos, calculate the average and star distribution, and refresh from the server. Empty reviews show an empty state. |
| FE-5 | Seven weekday toggles and one start/end time range per available day; validate times before saving. |

New workers go directly from successful registration verification to Category → Basic Information → Skills → Experience → Portfolio → Availability → Profile Preview. Each editable section saves through its existing API. Portfolio uploads/deletions save individually. Existing workers enter My Worker Profile after login/session restoration and can edit sections or restart setup. Customer Home and customer signup flow remain unchanged.

The preview is loaded from the server. “Finish setup” returns to My Worker Profile; it does not claim to publish through a nonexistent API. The profile-detail completion percentage is calculated from populated category, name, city, bio, photo, skills and portfolio fields. It is not a backend approval or publication status.

## API integration

The existing `AuthService` HTTP client now supports JSON GET/PUT/DELETE and multipart uploads. `WorkerService` provides worker-domain operations through that client; it does not create another authentication transport. Browser requests keep `withCredentials`; native requests use the existing securely stored bearer token. An expired worker session offers “Sign in again.”

| Method | Endpoint | Contract |
| --- | --- | --- |
| GET | `/api/user/me` | `user`: authenticated profile; must be a worker |
| PUT | `/api/worker/profile` | JSON profile/category/experience fields, or multipart `profilePicture` plus text fields; returns `user` |
| PUT | `/api/worker/skills` | `skills` array, `serviceCategory`, optional `hourlyRate`; returns partial `user` |
| PUT | `/api/worker/availability` | `availability` object keyed by weekdays, each `{available, from, to}`; returns `availability` |
| POST | `/api/worker/portfolio` | Multipart `image` and `caption`; returns `item` with server `_id` and image URL |
| DELETE | `/api/worker/portfolio/:itemId` | Returns updated `portfolio` |
| GET | `/api/reviews/worker/:workerId` | Returns `reviews` with populated customer data |

Image selection accepts JPG/JPEG, PNG and WebP, up to 5 MB per image. Cloudinary upload errors are displayed; upload success is not fabricated. Gallery deletion uses the server item ID and returned portfolio.

## Backend gaps retained

The reference backend was read only. No changes were made to it.

- No category/skill catalogue endpoint exists. The mockup's category labels and skill suggestions are frontend choices, and the backend stores free text. They are not presented as fetched data.
- Employment-history entries, qualifications and certificates have no model fields or persistence endpoints. FE-3 supports years of experience and portfolio; the screen explains the unsupported detailed records.
- Availability stores one range per day. The mockup's “add another slot” control cannot be implemented persistently with this schema.
- No publish/draft state, publish action, portfolio-caption update, worker review editing, or review-reply API exists. Reviews remain read-only and can be refreshed.
- The worker profile endpoint does not update phone numbers or unset an existing email. Existing email cannot be cleared in the form. A previously supplied hourly rate must remain numeric; clearing it is not silently presented as saved.
- Uploads require the running backend's Cloudinary credentials and preset. They were not changed or inspected for secrets.

## Frontend files

Created:

- `lib/models/worker_profile.dart`
- `lib/services/worker_service.dart`
- `lib/screens/worker/worker_catalog.dart`
- `lib/screens/worker/worker_widgets.dart`
- `lib/screens/worker/worker_setup_screen.dart`
- `lib/screens/worker/worker_profile_screen.dart`
- `lib/screens/worker/worker_reviews_screen.dart`
- `test/worker_service_test.dart`, `test/worker_screens_test.dart`
- `assets/fonts/Inter-{Regular,Medium,SemiBold,Bold}.ttf`, `assets/fonts/OFL.txt`
- This guide.

Modified:

- `lib/services/auth_service.dart`: reuse authenticated transport for worker methods/multipart; expose local session cleanup without changing logout ordering.
- `lib/routes/app_routes.dart`: two guarded worker routes; existing Home dispatches workers to their profile.
- `lib/screens/auth/signup_verify_phone_screen.dart`: workers continue to profile setup after registration verification.
- `pubspec.yaml`, `pubspec.lock`: image picker, explicit HTTP parser dependency, font assets.
- Generated plugin registrations: `linux/flutter/generated_plugin_registrant.cc`, `linux/flutter/generated_plugins.cmake`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake`.

## Run and verify

The actual backend is already running on port 5000. If restarting it is necessary, run the following in its actual checkout with its existing dependencies/configuration. The reference package defines `npm start` as `node app.js`; the actual checkout path was not supplied. Do not run a second server or reconfigure the reference folder.

```powershell
npm start
```

Chrome uses the running backend's verified allowed origin:

```powershell
Set-Location D:\serviqo-app-main
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 3000 --dart-define=API_BASE_URL=http://localhost:5000
```

USB Android requires USB debugging enabled and authorized. Substitute the listed phone's ID:

```powershell
Set-Location D:\serviqo-app-main
& D:\andrstdd\platform-tools\adb.exe devices -l
& D:\andrstdd\platform-tools\adb.exe -s DEVICE_ID reverse tcp:5000 tcp:5000
flutter run -d DEVICE_ID --dart-define=API_BASE_URL=http://127.0.0.1:5000
```

The installed Java 25.0.3 is incompatible with the project's Gradle 8.14. Select a compatible JDK, such as JDK 17, before Android launch; substitute its real installation directory:

```powershell
flutter config --jdk-dir='C:\path\to\jdk-17'
flutter doctor -v
```

No global JDK setting or Gradle version was changed. The failed build's automatic Gradle-property migration was reverted. Module 1's debug HTTP permission remains in use for ADB reverse. No emulator is required.

Frontend checks:

```powershell
flutter analyze --no-fatal-infos
flutter test
flutter build web --debug --no-wasm-dry-run
flutter test --platform chrome test/worker_service_test.dart test/worker_screens_test.dart
```

The browser-test command uses mocked HTTP and image selection; it is not an authenticated live acceptance test.

## Manual acceptance checklist

1. Register a worker and verify the real OTP; confirm direct category setup. Register/login a customer and confirm the existing customer Home remains intact.
2. Save each worker setup step, then reload/sign in again to verify persistence. Test required fields, email, negative/invalid years and rates, custom skills, and a previously saved custom category.
3. Pick/upload a profile photo and captioned portfolio images in Chrome and on Android. Test cancel, unsupported/oversized files, upload errors, and confirmed portfolio deletion.
4. Save unavailable days and valid daily time ranges. Reject equal/reversed times. Reload the profile to verify every weekday.
5. Check real and empty review lists, calculated distribution, date/photo fallback, pull-to-refresh, expired-session recovery, and backend/network errors.

Live authenticated updates require an authorized worker test account, successful backend uploads, and a connected phone. No test credentials were supplied and ADB listed no Android device during implementation.

## Verification results

- Dependency resolution passed.
- Analysis completed with no errors or warnings; existing Module 1 style/deprecation notices remain.
- All 21 VM tests passed: seven unchanged Module 1 auth tests, eight worker API contract/validation tests, and six worker screen tests covering setup, photo selection, portfolio add/delete, error recovery, reviews, and customer route preservation. HTTP and image selection are mocked in these tests.
- The final web debug build passed.
- Live read-only checks passed: `/api/workers?limit=1`, an actual `/api/workers/:id`, and that worker's `/api/reviews/worker/:id`. The profile returned seven availability days and portfolio items; reviews returned an empty list. No private account data was logged.
- Protected `/api/user/me` returned the expected 401 without credentials; a worker-profile PUT CORS preflight allowed `http://localhost:3000`, credentials, JSON and authorization headers.
- Chrome browser tests were attempted but Flutter could not launch its headless browser after three attempts. An isolated hidden Chrome diagnostic launch exited with no diagnostic output. Browser execution remains unverified; successful web compilation is not claimed as a live Chrome flow test.
- Android build was attempted and failed before app compilation because of Java 25.0.3 / Gradle 8.14 incompatibility. ADB again listed no USB device.
- Backend Git diff remained empty throughout this module. No backend test accounts or data were created or changed.
