import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../theme/app_theme.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common_widgets.dart';

class _OnboardingSlide {
  final String imagePath;
  final String title;
  final String subtitle;
  final bool isLastSlide;

  const _OnboardingSlide({
    required this.imagePath,
    required this.title,
    required this.subtitle,
    this.isLastSlide = false,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      imagePath: 'assets/images/hero_image_1.png',
      title: 'AI-matched pros, in seconds',
      subtitle:
          'Our intelligent recruiter scans skills, ratings, and location to find the right fit — fast.',
    ),
    _OnboardingSlide(
      imagePath: 'assets/images/hero_image_2.png',
      title: 'Transparent PKR pricing',
      subtitle:
          'Know the market rate instantly. No surprises, no haggling at the door.',
    ),
    _OnboardingSlide(
      imagePath: 'assets/images/hero_image_3.png',
      title: 'Verified professionals',
      subtitle:
          'Every worker reviewed and CNIC-verified. Track every job in real time.',
      isLastSlide: true,
    ),
  ];

  void _skip() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.roleSelect);
  }

  void _next() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.roleSelect);
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushNamed(AppRoutes.login);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 20, top: 8),
                child: TextButton(
                  onPressed: _skip,
                  child: Text(
                    'Skip',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy600,
                    ),
                  ),
                ),
              ),
            ),

            // PageView for slides
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemCount: _slides.length,
                itemBuilder: (_, index) {
                  final slide = _slides[index];
                  return _SlideContent(slide: slide);
                },
              ),
            ),

            // Dot indicator
            SmoothPageIndicator(
              controller: _pageController,
              count: _slides.length,
              effect: ExpandingDotsEffect(
                activeDotColor: AppColors.navy600,
                dotColor: AppColors.border,
                dotHeight: 8,
                dotWidth: 8,
                expansionFactor: 3.5,
                spacing: 6,
              ),
            ),

            const SizedBox(height: 32),

            // Action buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  if (_slides[_currentIndex].isLastSlide) ...[
                    PrimaryButton(
                      label: 'Get Started',
                      onPressed: _next,
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: _goToLogin,
                      child: Text(
                        'I already have an account',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.cyan700,
                        ),
                      ),
                    ),
                  ] else
                    PrimaryButton(
                      label: 'Next',
                      onPressed: _next,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SlideContent extends StatelessWidget {
  final _OnboardingSlide slide;

  const _SlideContent({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // Hero image card
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              slide.imagePath,
              width: double.infinity,
              height: 320,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 28),

          // Title
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.navy900,
              letterSpacing: -0.3,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 12),

          // Subtitle
          Text(
            slide.subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
