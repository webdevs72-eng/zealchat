import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/onboarding_provider.dart';
import 'kyc_dob_screen.dart';
import 'kyc_address_screen.dart';
import 'kyc_bvn_screen.dart';
import 'kyc_photo_screen.dart';
import 'kyc_review_screen.dart';

/// Standalone Tier 1 upgrade flow for existing users
/// This allows users to upgrade from within the app without going through full onboarding
class Tier1UpgradeFlowScreen extends ConsumerStatefulWidget {
  const Tier1UpgradeFlowScreen({super.key});

  @override
  ConsumerState<Tier1UpgradeFlowScreen> createState() => _Tier1UpgradeFlowScreenState();
}

class _Tier1UpgradeFlowScreenState extends ConsumerState<Tier1UpgradeFlowScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize the onboarding provider to start at KYC DOB step
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(onboardingProvider.notifier).goToStep(OnboardingStep.kycDob);
    });
  }

  @override
  Widget build(BuildContext context) {
    final onboardingState = ref.watch(onboardingProvider);

    // Listen for completion and navigate back
    ref.listen(onboardingProvider, (previous, current) {
      if (current.currentStep == OnboardingStep.success || 
          current.currentStep == OnboardingStep.complete) {
        // Upgrade complete, go back to wallet
        context.go('/wallet');
      }
    });

    // Route to appropriate KYC screen based on current step
    Widget currentScreen;
    switch (onboardingState.currentStep) {
      case OnboardingStep.kycDob:
        currentScreen = const KycDobScreen();
        break;
      
      case OnboardingStep.kycAddress:
        currentScreen = const KycAddressScreen();
        break;
      
      case OnboardingStep.kycBvn:
        currentScreen = const KycBvnScreen();
        break;
      
      case OnboardingStep.kycPhoto:
        currentScreen = const KycPhotoScreen();
        break;
      
      case OnboardingStep.kycReview:
        currentScreen = const KycReviewScreen();
        break;
      
      case OnboardingStep.success:
      case OnboardingStep.complete:
        currentScreen = _buildSuccessScreen(context);
        break;
      
      default:
        // If somehow in wrong step, start at DOB
        currentScreen = const KycDobScreen();
    }

    return WillPopScope(
      onWillPop: () async {
        // Allow back navigation to wallet
        return true;
      },
      child: currentScreen,
    );
  }

  Widget _buildSuccessScreen(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 80,
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Tier 1 Upgrade Complete!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Your virtual account is ready. You can now fund your wallet via bank transfer.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                ElevatedButton(
                  onPressed: () {
                    context.go('/wallet');
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 48,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Go to Wallet',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
