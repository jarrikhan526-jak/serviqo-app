import 'package:flutter/material.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/role_select_screen.dart';
import '../screens/auth/signup_profile_screen.dart';
import '../screens/auth/signup_verify_phone_screen.dart';
import '../screens/auth/signup_password_screen.dart';
import '../screens/auth/signup_success_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/login_otp_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/error_state_screen.dart';
import '../screens/home/home_screen.dart';
import '../services/auth_service.dart';
import '../screens/worker/worker_setup_screen.dart';
import '../screens/worker/worker_profile_screen.dart';
import '../screens/worker/worker_reviews_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String roleSelect = '/role-select';
  static const String signupProfile = '/signup/profile';
  static const String signupVerifyPhone = '/signup/verify-phone';
  static const String signupPassword = '/signup/password';
  static const String signupSuccess = '/signup/success';
  static const String login = '/login';
  static const String loginOtp = '/login/otp';
  static const String forgotPassword = '/forgot-password';
  static const String errorState = '/error';
  static const String home = '/home';
  static const String workerSetup = '/worker/setup';
  static const String workerReviews = '/worker/reviews';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashScreen(),
        onboarding: (_) => const OnboardingScreen(),
        roleSelect: (_) => const RoleSelectScreen(),
        signupProfile: (_) => const SignupProfileScreen(),
        signupVerifyPhone: (_) => const SignupVerifyPhoneScreen(),
        signupPassword: (_) => const SignupPasswordScreen(),
        signupSuccess: (_) => AuthService.instance.user == null
            ? const LoginScreen()
            : AuthService.instance.user?['role'] == 'worker'
                ? const WorkerSetupScreen()
                : const SignupSuccessScreen(),
        login: (_) => const LoginScreen(),
        loginOtp: (_) => const LoginOtpScreen(),
        forgotPassword: (_) => const ForgotPasswordScreen(),
        errorState: (_) => const ErrorStateScreen(),
        home: (_) => AuthService.instance.user == null
            ? const LoginScreen()
            : AuthService.instance.user?['role'] == 'worker'
                ? const WorkerProfileScreen()
                : const HomeScreen(),
        workerSetup: (_) => AuthService.instance.user == null
            ? const LoginScreen()
            : AuthService.instance.user?['role'] == 'worker'
                ? const WorkerSetupScreen()
                : const HomeScreen(),
        workerReviews: (_) => AuthService.instance.user == null
            ? const LoginScreen()
            : AuthService.instance.user?['role'] == 'worker'
                ? const WorkerReviewsScreen()
                : const HomeScreen(),
      };
}
