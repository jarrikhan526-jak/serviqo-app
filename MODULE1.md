# Module 1 frontend integration

Scope follows the existing README milestone: onboarding, customer/worker account creation, phone verification, password login, OTP login, password recovery, and authenticated entry to the existing Home screen. No separate Module 1 requirements document was present. Job discovery, AI matching, booking, worker dashboards, and profile editing are outside this authentication milestone; their existing Home entry points remain unchanged.

The Serviqo theme and existing screens are retained. Signup now follows profile → password → phone verification → success, because the backend requires a password when creating the account. Password recovery reuses the verification and password screens. Social login has no reference backend endpoint and shows an explanatory message.

## API contract

All auth endpoints below use POST under `/api/auth` with JSON:

| Endpoint | Request fields |
| --- | --- |
| `check-availability` | `phone`, `email` |
| `signup` | `name`, `phone`, optional `email`, `password`, `role` |
| `verify-otp` | `userId`, `otp` |
| `login` | `identifier`, `password` |
| `request-login-otp` | `phone`, `role` |
| `verify-login-otp` | `userId`, `otp` |
| `resend-otp` | `userId` |
| `forgot-password` | `identifier` |
| `reset-password` | `userId`, `otp`, `newPassword` |
| `logout` | empty object |

Session restoration uses `GET /api/user/me`. Chrome sends cookies with credentials and leaves the HTTP-only token to the browser. Native clients capture the token cookie, send it as the backend-supported Bearer header, and persist it using secure storage when remembered. Passwords and OTPs are never persisted. Unremembered sessions remain in memory; the web backend cookie retains its server-defined lifetime, but the app does not automatically restore it. Logout calls the backend and then clears local state.

New mobile phone numbers use `+923…`. Existing accounts stored in common local/international formats are looked up through the same documented endpoints; no backend normalization is assumed.

## Run locally (PowerShell)

The actual backend is already running. If restarting your actual backend checkout is necessary, use its existing configuration and dependencies:

```powershell
Set-Location 'C:\path\to\actual-backend'
npm start
```

The reference `backend/package.json` defines `npm start` as `node app.js`. Do not start a second server or install/configure the reference copy. The actual backend checkout location was not supplied.

Chrome must use the origin allowed by the running backend. The reference default is `http://localhost:3000`:

```powershell
Set-Location D:\serviqo-app-main
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 3000 --dart-define=API_BASE_URL=http://localhost:5000
```

For USB Android, enable USB debugging, connect the phone, accept the phone's authorization prompt, and use its device ID from the list:

```powershell
Set-Location D:\serviqo-app-main
& D:\andrstdd\platform-tools\adb.exe devices -l
& D:\andrstdd\platform-tools\adb.exe -s DEVICE_ID reverse tcp:5000 tcp:5000
flutter run -d DEVICE_ID --dart-define=API_BASE_URL=http://127.0.0.1:5000
```

The debug Android manifest permits cleartext HTTP for local testing. Reapply reverse forwarding after reconnecting the phone. Production requires an HTTPS API URL and appropriate server CORS/cookie configuration.

The current machine's Android Studio bundles Java 25.0.3, which the installed Flutter build reports as incompatible with this project's Gradle 8.14. Install/select a compatible JDK (for example JDK 17), then point Flutter at its real installation directory before the phone launch:

```powershell
flutter config --jdk-dir='C:\path\to\jdk-17'
flutter doctor -v
```

No global Flutter JDK setting or Gradle version was changed during implementation.

## Manual acceptance checks

1. Register both roles with a unique phone and optional valid email; verify the actual WhatsApp code and confirm the returned name/role.
2. Confirm duplicate phone/email, invalid input, incorrect/expired OTP, resend failure, and connection errors are visible.
3. Sign in by password for each role; verify wrong credentials and mismatched role selection cannot enter Home.
4. Sign in using WhatsApp OTP. Resume verification of an unverified account using password login and Resend code.
5. Request a reset code, set matching passwords of at least eight characters, then sign in with the new password.
6. Restart with and without Keep me signed in; check expired-session restoration and logout.

Full live authentication requires a test account and functioning backend WhatsApp delivery. The reference backend can return success without sending a code when WhatsApp OTP is disabled; development responses may include an OTP. The frontend does not invent or auto-fill codes. Signup delivery failure can occur after the backend has created the account; recover through OTP login or unverified password login instead of repeating signup. These are existing backend behaviors.

## Frontend files changed

- `lib/screens/auth/{login,login_otp,forgot_password,signup_profile,signup_password,signup_verify_phone,signup_success}_screen.dart`
- `lib/screens/splash/splash_screen.dart`, `lib/screens/home/home_screen.dart`, `lib/routes/app_routes.dart`
- Added `lib/services/auth_service.dart`, `lib/services/transport.dart`, `lib/services/transport_native.dart`, `lib/services/transport_web.dart`, and `lib/widgets/auth_feedback.dart`
- `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, and `android/app/src/debug/AndroidManifest.xml`
- Generated secure-storage plugin registrations: `linux/flutter/generated_plugin_registrant.cc`, `linux/flutter/generated_plugins.cmake`, `macos/Flutter/GeneratedPluginRegistrant.swift`, `windows/flutter/generated_plugin_registrant.cc`, `windows/flutter/generated_plugins.cmake`
- Replaced obsolete `test/widget_test.dart` with `test/auth_service_test.dart`; added this guide.

The backend was not edited. Its pre-existing `package-lock.json` working-tree change was left in place.

## Verification results

- `flutter pub get`: passed.
- `flutter analyze --no-fatal-infos`: no errors or warnings; existing informational style/deprecation notices remain.
- `flutter test`: seven authentication contract, error-handling, phone-format compatibility, and native session tests passed with mocked HTTP/storage.
- `flutter build web --debug --no-wasm-dry-run`: passed.
- Live `/api/user/me`: returned the expected unauthenticated 401; CORS preflight accepted `http://localhost:3000` and credentialed JSON requests.
- `flutter build apk --debug`: blocked by Java 25.0.3 / Gradle 8.14 incompatibility before application compilation.
- ADB device list: empty. Live login/signup/reset/WhatsApp delivery and physical-phone session persistence remain unverified without credentials, OTP delivery, and a connected phone.
