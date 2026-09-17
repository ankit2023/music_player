import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_typography.dart';
import '../../logic/mock/mock_data.dart';
import 'widgets/onboarding_indicator.dart';
import 'widgets/onboarding_page_item.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_currentPage < MockData.onboardingSteps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      context.goToPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLastPage = _currentPage == MockData.onboardingSteps.length - 1;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!isLastPage)
            TextButton(
              onPressed: () => context.goToPermission(),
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
                itemCount: MockData.onboardingSteps.length,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder: (context, index) {
                  return OnboardingPageItem(
                    step: MockData.onboardingSteps[index],
                  );
                },
              ),
            ),
            Gap(20.h),
            OnboardingIndicator(
              count: MockData.onboardingSteps.length,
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
    );
  }
}
