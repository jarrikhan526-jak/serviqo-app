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
import '../screens/jobs/jobs_screen.dart';
import '../screens/jobs/job_form_screen.dart';
import '../screens/jobs/job_detail_screen.dart';
import '../screens/account/account_screen.dart';
import '../screens/dashboard/dashboard_screens.dart';
import '../screens/recommendations/recommendations_screen.dart';
import '../screens/bidding/available_jobs_screen.dart';
import '../screens/bidding/proposal_form_screen.dart';
import '../screens/bidding/my_proposals_screen.dart';
import '../screens/bidding/job_proposals_screen.dart';
import '../screens/tracking/customer_tracking_screens.dart';
import '../screens/tracking/worker_tracking_screens.dart';
import '../screens/tracking/communication_screens.dart';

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
  static const String workerProfile = '/worker/profile';
  // Module 9 — recommended workers.
  static const String recommendations = '/jobs/recommendations';
  static const String workerPublicProfile = '/workers/profile';
  static const String jobs = '/jobs';
  static const String jobCreate = '/jobs/create';
  static const String jobDetail = '/jobs/detail';
  static const String account = '/account';
  // Module 4 — bidding & proposals (real API).
  static const String findJobs = '/work/jobs';
  static const String workerJobDetail = '/work/jobs/detail';
  static const String proposalForm = '/work/proposal/new';
  static const String myProposals = '/work/proposals';
  static const String myProposalDetail = '/work/proposals/detail';
  static const String jobProposals = '/jobs/proposals';
  static const String proposalDetail = '/jobs/proposals/detail';
  static const String compareProposals = '/jobs/proposals/compare';
  static const String confirmSelection = '/jobs/proposals/confirm';
  // Module 5 — tracking & communication (frontend demo only).
  static const String activeJobs = '/tracking/active';
  static const String trackJob = '/tracking/job';
  static const String assignedJobs = '/work/assigned';
  static const String assignedJobDetail = '/work/assigned/detail';
  static const String updateJobStatus = '/work/assigned/status';
  static const String markCompleted = '/work/assigned/complete';
  static const String notifications = '/notifications';
  static const String messages = '/messages';
  static const String conversation = '/messages/conversation';
  static const String confirmCompletion = '/tracking/confirm';
  static const String jobCompleted = '/tracking/completed';
  static const String jobHistory = '/tracking/history';
  static Widget _customer(Widget screen) => AuthService.instance.user == null
      ? const LoginScreen()
      : AuthService.instance.user?['role'] == 'customer'
          ? screen
          : const WorkerProfileScreen();

  static Widget _worker(Widget screen) => AuthService.instance.user == null
      ? const LoginScreen()
      : AuthService.instance.user?['role'] == 'worker'
          ? screen
          : const HomeScreen();

  static Widget _signedIn(Widget screen) =>
      AuthService.instance.user == null ? const LoginScreen() : screen;

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashScreen(),
        jobs: (_) => _customer(const JobsScreen()),
        jobCreate: (_) => _customer(const JobFormScreen()),
        jobDetail: (_) => _customer(const JobDetailScreen()),
        account: (_) => _customer(const AccountScreen()),
        // Module 4 — bidding & proposals (real API)
        findJobs: (_) => _worker(const AvailableJobsScreen()),
        workerJobDetail: (_) => _worker(const WorkerJobDetailScreen()),
        proposalForm: (_) => _worker(const ProposalFormScreen()),
        myProposals: (_) => _worker(const MyProposalsScreen()),
        myProposalDetail: (_) => _worker(const MyProposalDetailScreen()),
        jobProposals: (_) => _customer(const JobProposalsScreen()),
        proposalDetail: (_) => _customer(const ProposalDetailScreen()),
        compareProposals: (_) => _customer(const CompareProposalsScreen()),
        confirmSelection: (_) => _customer(const ConfirmSelectionScreen()),
        // Module 5 — tracking & communication (frontend demo only)
        activeJobs: (_) => _customer(const ActiveJobsScreen()),
        trackJob: (_) => _customer(const TrackJobScreen()),
        confirmCompletion: (_) => _customer(const ConfirmCompletionScreen()),
        jobCompleted: (_) => _customer(const JobCompletedScreen()),
        jobHistory: (_) => _customer(const JobHistoryScreen()),
        assignedJobs: (_) => _worker(const AssignedJobsScreen()),
        assignedJobDetail: (_) => _worker(const AssignedJobDetailScreen()),
        updateJobStatus: (_) => _worker(const UpdateJobStatusScreen()),
        markCompleted: (_) => _worker(const MarkCompletedScreen()),
        notifications: (_) => _signedIn(const NotificationsScreen()),
        messages: (_) => _signedIn(const MessagesInboxScreen()),
        conversation: (_) => _signedIn(const ConversationScreen()),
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
                ? const WorkerDashboardScreen()
                : const CustomerDashboardScreen(),
        workerProfile: (_) => _worker(const WorkerProfileScreen()),
        recommendations: (_) => _customer(const RecommendationsScreen()),
        workerPublicProfile: (_) =>
            _signedIn(const WorkerPublicProfileScreen()),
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
