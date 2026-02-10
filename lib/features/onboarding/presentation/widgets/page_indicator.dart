import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Animated dot indicator for onboarding pages.
class PageIndicator extends StatelessWidget {
  const PageIndicator({
    super.key,
    required this.pageCount,
    required this.currentPage,
  });

  final int pageCount;
  final int currentPage;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(pageCount, (index) {
        final isActive = index == currentPage;
        return AnimatedContainer(
          duration: AppTokens.durationNormal,
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: AppTokens.s1),
          width: isActive ? 24.0 : 8.0,
          height: 8.0,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primaryA10 : AppColors.surfaceA40,
            borderRadius: BorderRadius.circular(AppTokens.rFull),
          ),
        );
      }),
    );
  }
}
