import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/onboarding_provider.dart';

class Tier1PromptScreen extends ConsumerWidget {
  const Tier1PromptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingNotifier = ref.read(onboardingProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),

              // Icon
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.account_balance,
                  size: 80,
                  color: Theme.of(context).primaryColor,
                ),
              ),

              const SizedBox(height: 40),

              // Title
              Text(
                'Get Your Virtual Account',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Description
              Text(
                'Upgrade your account to get your own bank account number. Fund your wallet anytime by simply transferring money!',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 40),

              // Benefits
              _buildBenefit(
                context,
                Icons.account_balance_wallet,
                'Instant Wallet Funding',
                'Transfer money directly to your account',
              ),

              const SizedBox(height: 20),

              _buildBenefit(
                context,
                Icons.schedule,
                'Available 24/7',
                'Fund your wallet anytime, anywhere',
              ),

              const SizedBox(height: 20),

              _buildBenefit(
                context,
                Icons.flash_on,
                'No Charges',
                'Free virtual account with no monthly fees',
              ),

              const SizedBox(height: 20),

              _buildBenefit(
                context,
                Icons.verified_user,
                'Quick Setup',
                'Just 3 minutes to complete verification',
              ),

              const SizedBox(height: 60),

              // Upgrade Now Button
              ElevatedButton(
                onPressed: () {
                  onboardingNotifier.goToStep(OnboardingStep.kycDob);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Upgrade Now',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Skip Button
              TextButton(
                onPressed: () async {
                  // Complete basic onboarding and skip tier-1
                  final success = await onboardingNotifier.completeOnboarding();
                  if (success) {
                    onboardingNotifier.skipToComplete();
                  }
                },
                child: const Text(
                  'Skip for Now',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefit(
    BuildContext context,
    IconData icon,
    String title,
    String description,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).primaryColor,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
