import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/onboarding_provider.dart';
import 'welcome_screen.dart';
import 'profile_screen.dart';
import 'tier1_prompt_screen.dart';
import 'kyc_dob_screen.dart';
import 'kyc_address_screen.dart';
import 'kyc_bvn_screen.dart';
import 'kyc_photo_screen.dart';
import 'kyc_review_screen.dart';
import 'success_screen.dart';

/// Main onboarding wrapper that routes between onboarding screens
class OnboardingWrapper extends ConsumerWidget {
  const OnboardingWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingState = ref.watch(onboardingProvider);

    // Route to appropriate screen based on current step
    switch (onboardingState.currentStep) {
      case OnboardingStep.welcome:
        return const WelcomeScreen();
      
      case OnboardingStep.profile:
        return const ProfileScreen();
      
      case OnboardingStep.tier1Prompt:
        return const Tier1PromptScreen();
      
      case OnboardingStep.kycDob:
        return const KycDobScreen();
      
      case OnboardingStep.kycAddress:
        return const KycAddressScreen();
      
      case OnboardingStep.kycBvn:
        return const KycBvnScreen();
      
      case OnboardingStep.kycPhoto:
        return const KycPhotoScreen();
      
      case OnboardingStep.kycReview:
        return const KycReviewScreen();
      
      case OnboardingStep.success:
        return const SuccessScreen();
      
      case OnboardingStep.complete:
        // Onboarding complete - OnboardingCheckScreen will detect the change and show main app
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 80,
                ),
                SizedBox(height: 24),
                Text(
                  'Setup Complete!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Loading your account...'),
              ],
            ),
          ),
        );
    }
  }
}
