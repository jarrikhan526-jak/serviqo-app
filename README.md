# Serviqo — Flutter Frontend (30% Milestone)

**Skilled Pros, At Your Door.**

---

## 📁 Folder Structure

```
serviqo/
├── lib/
│   ├── main.dart                          # App entry point
│   ├── theme/
│   │   └── app_theme.dart                 # Colors, typography, design tokens
│   ├── routes/
│   │   └── app_routes.dart                # Named route configuration
│   ├── widgets/
│   │   └── common_widgets.dart            # Reusable: PrimaryButton, AppTextField, etc.
│   └── screens/
│       ├── splash/
│       │   └── splash_screen.dart         # Screen 01 — Animated splash
│       ├── onboarding/
│       │   └── onboarding_screen.dart     # Screen 02 — 3-slide onboarding PageView
│       ├── auth/
│       │   ├── role_select_screen.dart    # Screen 03 — Customer / Worker role select
│       │   ├── signup_profile_screen.dart # Screen 04a — Name, phone, email
│       │   ├── signup_verify_phone_screen.dart # Screen 04b — OTP + countdown
│       │   ├── signup_password_screen.dart     # Screen 04c — Create password
│       │   ├── signup_success_screen.dart      # Screen 04d — Welcome success
│       │   ├── login_screen.dart          # Screen 05 — Login with Customer/Worker toggle
│       │   ├── login_otp_screen.dart      # Screen 05b — Login via OTP
│       │   ├── forgot_password_screen.dart # Screen 05c — Reset password
│       │   └── error_state_screen.dart    # Screen 05d — Account not found
│       └── home/
│           └── home_screen.dart           # Screen 06 — Customer home (AI recruiter card)
├── assets/
│   └── images/
│       ├── serviqo_logo.png
│       ├── hero_image_1.png
│       ├── hero_image_2.png
│       └── hero_image_3.png
└── pubspec.yaml
```

---

## 🎨 Design System Implemented

| Token | Value |
|---|---|
| Navy-600 (Primary) | `#0D1B6E` |
| Cyan-500 (Accent) | `#00D4B8` |
| Navy-900 (Text) | `#040B2E` |
| Background | `#F7F8FC` |
| Surface | `#FFFFFF` |
| Border | `#D8DCF0` |

**Font:** Google Fonts — Inter  
**Border radius:** 8px default, 12–16px cards, pill for buttons

---

## 🗺️ Navigation Flow

```
Splash → Onboarding (3 slides)
                 ↓
           Role Select
           /         \
    (Customer)     (Worker)
          ↓              ↓
     Signup Profile (shared)
          ↓
     Verify Phone (OTP)
          ↓
     Set Password
          ↓
     Success Screen → Home

Onboarding → Login → Home
              ↓
         Login w/ OTP
              ↓
         Forgot Password
              ↓
         Error State (Account not found)
```

---

## 🚀 Setup & Run

### Prerequisites
- Flutter SDK ≥ 3.0.0
- Dart SDK ≥ 3.0.0

### Install & Run

```bash
cd serviqo
flutter pub get
flutter run
```

### Build APK (Debug)
```bash
flutter build apk --debug
```

---

## 📦 Dependencies

| Package | Purpose |
|---|---|
| `google_fonts` | Inter font family |
| `smooth_page_indicator` | Onboarding dot indicator |
| `pinput` | 6-digit OTP input |
| `shared_preferences` | Local session storage |

---

## ✅ Screens Implemented (14 screens / 30% milestone)

| # | Screen | File |
|---|---|---|
| 01 | Splash Screen | `splash/splash_screen.dart` |
| 02a | Onboarding Slide 1 (AI-matched pros) | `onboarding/onboarding_screen.dart` |
| 02b | Onboarding Slide 2 (PKR pricing) | `onboarding/onboarding_screen.dart` |
| 02c | Onboarding Slide 3 (Verified pros) | `onboarding/onboarding_screen.dart` |
| 03 | Role Select | `auth/role_select_screen.dart` |
| 04a | Signup — Profile | `auth/signup_profile_screen.dart` |
| 04b | Signup — Verify Phone | `auth/signup_verify_phone_screen.dart` |
| 04c | Signup — Password | `auth/signup_password_screen.dart` |
| 04d | Signup — Success | `auth/signup_success_screen.dart` |
| 05a | Login | `auth/login_screen.dart` |
| 05b | Login with OTP | `auth/login_otp_screen.dart` |
| 05c | Forgot Password | `auth/forgot_password_screen.dart` |
| 05d | Error State | `auth/error_state_screen.dart` |
| 06 | Home (Customer/Worker) | `home/home_screen.dart` |

---

## 🔌 Notes for the Team

- All navigation uses **named routes** defined in `routes/app_routes.dart`
- The `role` (customer/worker) is passed as a route argument from `RoleSelectScreen`
- Buttons use a **muted purple state** (`#8A94C8`) when disabled/pre-filled — matching designs exactly
- The success screen uses a **dark navy gradient** full-bleed background with cyan glow
- Replace hardcoded user name `"Ayesha"` with state management (Provider/Riverpod) in next milestone
