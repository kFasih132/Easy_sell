import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_text.dart';
import '../../../shared/widgets/atoms/app_text_button.dart';
import '../../../shared/widgets/molecules/register_form.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  bool _isLoading = false;
  String? _errorMessage;
  bool _agreeToTerms = false;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Top Gradient Header Banner
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.35,
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.sm,
                          top: AppSpacing.sm,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white),
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/login');
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppText(
                      'Create Account',
                      variant: AppTextVariant.displaySmall,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppText(
                      'Join EasySell and build your digital store',
                      variant: AppTextVariant.bodyMedium,
                      color: Colors.white.withOpacity(0.85),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Main Form Card Scrollable Area
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                isTablet ? AppSpacing.xl5 : AppSpacing.lg,
                screenHeight * 0.18,
                isTablet ? AppSpacing.xl5 : AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusXl2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                      border: Border.all(color: AppColors.outline),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RegisterForm(
                          onSubmit: _handleRegister,
                          onLogin: () => context.go('/login'),
                          isLoading: _isLoading,
                          errorMessage: _errorMessage,
                          agreeToTerms: _agreeToTerms,
                          onAgreeToTermsChanged: (value) {
                            setState(() {
                              _agreeToTerms = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppTextButton(
                        'Terms of Service',
                        onPressed: () => _showTermsDialog(),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      AppTextButton(
                        'Privacy Policy',
                        onPressed: () => _showPrivacyDialog(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppText(
                        'Already have an account? ',
                        variant: AppTextVariant.bodyMedium,
                        color: AppColors.textSecondary,
                      ),
                      AppTextButton(
                        'Sign In',
                        onPressed: () => context.go('/login'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleRegister(
    String name,
    String email,
    String password,
    String confirmPassword,
  ) async {
    if (!_agreeToTerms) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Please agree to the Terms of Service and Privacy Policy';
        });
      }
      return;
    }

    if (password != confirmPassword) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Passwords do not match';
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final authService = ref.read(authServiceProvider);

      User? user;
      try {
        final credential = await authService.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        user = credential.user;
      } catch (e) {
        if (e.toString().contains('PigeonUserDetails')) {
          await Future.delayed(const Duration(seconds: 1));
          user = authService.currentUser;
          if (user == null) {
            throw Exception('User creation failed: $e');
          }
        } else {
          rethrow;
        }
      }

      if (user != null) {
        try {
          await authService.updateUserProfile(displayName: name);
        } catch (e) {}

        final businessName = '$name Store';
        try {
          await authService.createUserDocument(
            uid: user.uid,
            email: email,
            displayName: name,
            businessName: businessName,
          );
        } catch (e) {}
      } else {
        throw Exception('User creation failed - no user returned');
      }

      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().contains('Exception: ')
              ? e.toString().replaceAll('Exception: ', '')
              : 'Sign up failed. Please check your data & try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: AppText(
          'Terms of Service',
          variant: AppTextVariant.titleLarge,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Last Updated: May 2026',
                variant: AppTextVariant.caption,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              AppText(
                '1. Acceptance of Terms',
                variant: AppTextVariant.titleSmall,
                color: AppColors.textPrimary,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppText(
                'By using EasySell POS, you agree to be bound by these Terms of Service. If you do not agree to these terms, please do not use our service.',
                variant: AppTextVariant.bodyMedium,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              AppText(
                '2. Use of Service',
                variant: AppTextVariant.titleSmall,
                color: AppColors.textPrimary,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppText(
                'EasySell POS is designed for legitimate business purposes. You may not use the service for any illegal or unauthorized activities.',
                variant: AppTextVariant.bodyMedium,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
        actions: [
          AppTextButton('Close', onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: AppText(
          'Privacy Policy',
          variant: AppTextVariant.titleLarge,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Last Updated: May 2026',
                variant: AppTextVariant.caption,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              AppText(
                '1. Information We Collect',
                variant: AppTextVariant.titleSmall,
                color: AppColors.textPrimary,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppText(
                'We collect information you provide directly to us, such as name, email address, and business information.',
                variant: AppTextVariant.bodyMedium,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
        actions: [
          AppTextButton('Close', onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
