import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_button.dart';
import '../../../shared/widgets/atoms/app_text.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Gradient decoration
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.45,
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -50,
                    right: -50,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -30,
                    left: -30,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.03),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main Scrollable Content
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? AppSpacing.xl5 : AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  // Glowing App Brand Identity
                  _buildBrandHeader(),
                  const SizedBox(height: AppSpacing.xl2),
                  // Welcome Card containing features & info
                  _buildMainCard(),
                  const SizedBox(height: AppSpacing.xl3),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomActions(context, isTablet),
    );
  }

  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.point_of_sale_rounded,
              size: 48,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppText(
          'EasySell POS',
          variant: AppTextVariant.displaySmall,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppText(
          'Simplify Sales & Grow Your Business',
          variant: AppTextVariant.bodyMedium,
          color: Colors.white.withOpacity(0.85),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildMainCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
        border: Border.all(color: AppColors.outline),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          _buildFeaturesGrid(),
          const Divider(height: AppSpacing.xl4),
          _buildBenefitsSection(),
        ],
      ),
    );
  }

  Widget _buildFeaturesGrid() {
    final features = [
      {
        'icon': Icons.point_of_sale_rounded,
        'title': 'Easy POS',
        'description': 'Sell in seconds with cash/card/transfer options',
        'color': AppColors.primary,
      },
      {
        'icon': Icons.inventory_2_rounded,
        'title': 'Inventory',
        'description': 'Real-time stock count & low stock alerts',
        'color': AppColors.secondary,
      },
      {
        'icon': Icons.analytics_rounded,
        'title': 'Analytics',
        'description': 'Visual sales summaries & business insights',
        'color': AppColors.accent,
      },
      {
        'icon': Icons.receipt_long_rounded,
        'title': 'Receipts',
        'description': 'PDF digital receipts for your customers',
        'color': AppColors.success,
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.9,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final feat = features[index];
        final iconColor = feat['color'] as Color;

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.04),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: iconColor.withOpacity(0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  feat['icon'] as IconData,
                  color: iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppText(
                feat['title'] as String,
                variant: AppTextVariant.titleMedium,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: AppText(
                  feat['description'] as String,
                  variant: AppTextVariant.caption,
                  color: AppColors.textSecondary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBenefitsSection() {
    final benefits = [
      'No hidden fees or subscriptions',
      'Offline mode keeps you selling anywhere',
      'Intuitive design for rapid checkout operations',
      'Automatic local database protection & sync',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          'Core Highlights',
          variant: AppTextVariant.titleLarge,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        const SizedBox(height: AppSpacing.md),
        ...benefits.map(
          (benefit) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppText(
                    benefit,
                    variant: AppTextVariant.bodyMedium,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(BuildContext context, bool isTablet) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? AppSpacing.xl5 : AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.outline),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              'Get Started',
              variant: AppButtonVariant.primary,
              size: AppButtonSize.large,
              onPressed: () => context.go('/register'),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              'Sign In to Account',
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.large,
              onPressed: () => context.go('/login'),
            ),
          ],
        ),
      ),
    );
  }
}
