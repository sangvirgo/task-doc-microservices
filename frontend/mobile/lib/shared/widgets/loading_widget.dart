// lib/shared/widgets/loading_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_theme.dart';
import 'decorative_patterns.dart';

/// Full-screen loading screen with Slack logo and glowing ambient lighting.
class AppLoadingScreen extends StatelessWidget {
  const AppLoadingScreen({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      body: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            const MeshAmbientGlow(
              radius: 90,
              opacity: 0.35,
              color1: AppColors.primaryLight,
              color2: AppColors.accent,
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SlackLogoIcon(size: 54)
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(
                      begin: const Offset(0.95, 0.95),
                      end: const Offset(1.08, 1.08),
                      duration: 1000.ms,
                      curve: Curves.easeInOut,
                    ),
                const SizedBox(height: 24),
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                    strokeWidth: 2.5,
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: 18),
                  Text(
                    message!,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ).animate().fadeIn(duration: 250.ms),
    );
  }
}

/// Inline loading indicator for list content.
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
            strokeWidth: 2.5,
          ),
        ),
      ),
    );
  }
}

/// Skeleton shimmer card for loading placeholders.
class ShimmerCard extends StatelessWidget {
  const ShimmerCard({super.key, this.height = 88});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(
          duration: 1400.ms,
          color: AppColors.surfaceLight.withValues(alpha: 0.6),
        );
  }
}

/// List of shimmer cards for loading state.
class ShimmerCardList extends StatelessWidget {
  const ShimmerCardList({super.key, this.count = 5});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      itemBuilder: (context, index) => const ShimmerCard(),
    );
  }
}
