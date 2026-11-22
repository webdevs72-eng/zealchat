import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'onboarding_wrapper.dart';

/// Screen that checks if user has completed onboarding
/// Redirects to onboarding or main app accordingly
class OnboardingCheckScreen extends ConsumerWidget {
  final Widget mainApp;

  const OnboardingCheckScreen({
    super.key,
    required this.mainApp,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      // Not logged in, show main app (will handle auth)
      return mainApp;
    }

    // Listen to user document for real-time onboarding status
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Error state
        if (snapshot.hasError) {
          print('❌ Error checking onboarding status: ${snapshot.error}');
          // On error, proceed to main app
          return mainApp;
        }

        // Check if user has completed onboarding
        final data = snapshot.data?.data();
        final hasCompleted = 
            (data as Map<String, dynamic>?)?['has_completed_onboarding'] ?? false;

        if (hasCompleted) {
          return mainApp;
        } else {
          return const OnboardingWrapper();
        }
      },
    );
  }
}
