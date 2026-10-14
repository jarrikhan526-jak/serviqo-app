import '../../services/auth_service.dart';
import '../../widgets/auth_feedback.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';
import '../../theme/app_theme.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';

class SignupVerifyPhoneScreen extends StatefulWidget {
  const SignupVerifyPhoneScreen({super.key});

  @override
  State<SignupVerifyPhoneScreen> createState() =>
      _SignupVerifyPhoneScreenState();
}

class _SignupVerifyPhoneScreenState extends State<SignupVerifyPhoneScreen> {
  int _countdown = 48;
  Timer? _timer;
  final _pinController = TextEditingController();
  bool _pinComplete = false;
  bool _initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized && _args['resume'] == true) {
      _timer?.cancel();
      _countdown = 0;
    }
    _initialized = true;
  }

  Map<String, dynamic> get _args =>
      ModalRoute.of(context)?.settings.arguments is Map<String, dynamic>
          ? ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>
          : {};
  Future<void> _resend() async {
    final result = await authTask(context, () {
      if (_args['mode'] == 'reset') {
        return AuthService.instance.request('auth/forgot-password',
            {'identifier': normalizeIdentifier(_args['phone'])});
      }
      if (_args['mode'] == 'login') {
        return AuthService.instance.request('auth/request-login-otp',
            {'phone': _args['phone'], 'role': _args['role']});
      }
      return AuthService.instance
          .request('auth/resend-otp', {'userId': _args['userId']});
    });
    if (mounted && result != null) {
      _pinController.clear();
      _startTimer();
      authMessage(context, 'Code sent through WhatsApp.');
    }
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _countdown = 48);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown == 0) {
        t.cancel();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_args['userId'] is! String) {
      authMessage(context, 'Request a code first.');
      return;
    }
    if (_args['mode'] == 'reset') {
      Navigator.of(context).pushNamed(AppRoutes.signupPassword, arguments: {
        'reset': true,
        'userId': _args['userId'],
        'otp': _pinController.text
      });
      return;
    }
    final result = await authTask(
        context,
        () => AuthService.instance.request(
            _args['mode'] == 'login'
                ? 'auth/verify-login-otp'
                : 'auth/verify-otp',
            {'userId': _args['userId'], 'otp': _pinController.text}));
    if (mounted && result != null) {
      Navigator.of(context).pushNamedAndRemoveUntil(
          _args['mode'] == 'login'
              ? AppRoutes.home
              : AuthService.instance.user?['role'] == 'worker'
                  ? AppRoutes.workerSetup
                  : AppRoutes.signupSuccess,
          (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: (MediaQuery.sizeOf(context).width - 90) / 6,
      height: 56,
      textStyle: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.navy900,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border.all(color: AppColors.navy600, width: 2),
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        color: AppColors.navy50,
        border: Border.all(color: AppColors.navy600, width: 1.5),
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: AppBackButton(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: StepProgressBar(totalSteps: 4, currentStep: 3),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.navy50,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: AppColors.navy600,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Verify your phone',
                      style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(
                              text: _args['resume'] == true
                                  ? 'Use Resend code to receive a WhatsApp code for\n'
                                  : 'We sent a WhatsApp code for\n'),
                          TextSpan(
                            text: _args['phone']?.toString() ??
                                'your registered phone',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.navy900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // OTP input
                    Pinput(
                      controller: _pinController,
                      length: 6,
                      defaultPinTheme: defaultPinTheme,
                      focusedPinTheme: focusedPinTheme,
                      submittedPinTheme: submittedPinTheme,
                      onCompleted: (_) => setState(() => _pinComplete = true),
                      onChanged: (v) =>
                          setState(() => _pinComplete = v.length == 6),
                    ),
                    const SizedBox(height: 20),

                    // Resend
                    Center(
                      child: _countdown > 0
                          ? RichText(
                              text: TextSpan(
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                                children: [
                                  const TextSpan(text: 'Resend code in '),
                                  TextSpan(
                                    text: '${_countdown}s',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.navy600,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : GestureDetector(
                              onTap: _resend,
                              child: Text(
                                'Resend code',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.cyan700,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _pinComplete ? _verify : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _pinComplete
                            ? AppColors.navy600
                            : const Color(0xFF8A94C8),
                        shape: const StadiumBorder(),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Verify code',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward,
                              size: 18, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text(
                      'Back',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
