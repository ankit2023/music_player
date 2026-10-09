import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_typography.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/banner_ad_widget.dart';
import '../../data/models/onboarding_step_model.dart';
import '../../data/services/preference_service.dart';
import 'widgets/onboarding_indicator.dart';
import 'widgets/onboarding_page_item.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final List<OnboardingStepModel> _steps = OnboardingStepModel.defaultSteps;
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    await sl<PreferenceService>().setFirstTime(false);
    if (mounted) {
      context.goToPermission();
    }
  }

  void _onNext() {
    if (_currentPage < _steps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLastPage = _currentPage == _steps.length - 1;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!isLastPage)
            TextButton(
              onPressed: _completeOnboarding,
              child: Text(
                'Skip',
                style: AppTypography.titleSmall(theme.colorScheme.onSurface),
              ),
            ),
          Gap(12.w),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _steps.length,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder: (context, index) {
                  return OnboardingPageItem(
                    step: _steps[index],
                  );
                },
              ),
            ),
            Gap(20.h),
            OnboardingIndicator(
              count: _steps.length,
              activeIndex: _currentPage,
              activeColor: theme.primaryColor,
            ),
            Gap(28.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _onNext,
                  child: Text(
                    isLastPage ? 'Get Started' : 'Next Step',
                  ),
                ),
              ),
            ),
            Gap(20.h),
          ],
        ),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: BannerAdWidget(placementId: 'onboarding'),
      ),
    );
  }
}
