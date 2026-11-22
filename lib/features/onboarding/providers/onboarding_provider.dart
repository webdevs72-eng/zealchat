import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';

// ============================================================================
// STATE CLASSES
// ============================================================================

class OnboardingState {
  final bool isLoading;
  final String? error;
  final OnboardingStep currentStep;
  final String? customerId;
  final String tier;
  final Map<String, dynamic> formData;
  final VirtualAccountData? virtualAccount;

  OnboardingState({
    this.isLoading = false,
    this.error,
    this.currentStep = OnboardingStep.welcome,
    this.customerId,
    this.tier = 'tier0',
    this.formData = const {},
    this.virtualAccount,
  });

  OnboardingState copyWith({
    bool? isLoading,
    String? error,
    OnboardingStep? currentStep,
    String? customerId,
    String? tier,
    Map<String, dynamic>? formData,
    VirtualAccountData? virtualAccount,
  }) {
    return OnboardingState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      currentStep: currentStep ?? this.currentStep,
      customerId: customerId ?? this.customerId,
      tier: tier ?? this.tier,
      formData: formData ?? this.formData,
      virtualAccount: virtualAccount ?? this.virtualAccount,
    );
  }
}

enum OnboardingStep {
  welcome,
  profile,
  tier1Prompt,
  kycDob,
  kycAddress,
  kycBvn,
  kycPhoto,
  kycReview,
  success,
  complete,
}

class VirtualAccountData {
  final String accountNumber;
  final String bank;
  final String accountName;

  VirtualAccountData({
    required this.accountNumber,
    required this.bank,
    required this.accountName,
  });

  factory VirtualAccountData.fromJson(Map<String, dynamic> json) {
    return VirtualAccountData(
      accountNumber: json['account_number'] ?? '',
      bank: json['bank'] ?? '',
      accountName: json['account_name'] ?? '',
    );
  }
}

// ============================================================================
// PROVIDER
// ============================================================================

final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, OnboardingState>((ref) {
  return OnboardingNotifier();
});

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(OnboardingState());

  final _functions = FirebaseFunctions.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final _auth = FirebaseAuth.instance;

  // ==========================================================================
  // NAVIGATION
  // ==========================================================================

  void goToStep(OnboardingStep step) {
    state = state.copyWith(currentStep: step, error: null);
  }

  void nextStep() {
    final currentIndex = OnboardingStep.values.indexOf(state.currentStep);
    if (currentIndex < OnboardingStep.values.length - 1) {
      state = state.copyWith(
        currentStep: OnboardingStep.values[currentIndex + 1],
        error: null,
      );
    }
  }

  void previousStep() {
    final currentIndex = OnboardingStep.values.indexOf(state.currentStep);
    if (currentIndex > 0) {
      state = state.copyWith(
        currentStep: OnboardingStep.values[currentIndex - 1],
        error: null,
      );
    }
  }

  void skipToComplete() {
    state = state.copyWith(
      currentStep: OnboardingStep.complete,
      error: null,
    );
  }

  // ==========================================================================
  // FORM DATA MANAGEMENT
  // ==========================================================================

  void updateFormData(String key, dynamic value) {
    final updatedData = Map<String, dynamic>.from(state.formData);
    updatedData[key] = value;
    state = state.copyWith(formData: updatedData);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  // ==========================================================================
  // STEP 1: CREATE CUSTOMER (Tier-0)
  // ==========================================================================

  Future<bool> createCustomer({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      print('📞 Calling createPayscribeCustomer...');

      final result =
          await _functions.httpsCallable('createPayscribeCustomer').call({
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone': phone,
      });

      print('✅ Customer creation response: ${result.data}');

      if (result.data['success'] == true) {
        // Update form data
        updateFormData('first_name', firstName);
        updateFormData('last_name', lastName);
        updateFormData('email', email);
        updateFormData('phone', phone);

        state = state.copyWith(
          isLoading: false,
          customerId: result.data['customer_id'],
          tier: result.data['tier'] ?? 'tier0',
        );

        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result.data['error'] ?? 'Failed to create customer',
        );
        return false;
      }
    } catch (e) {
      print('❌ Error creating customer: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to create account: ${e.toString()}',
      );
      return false;
    }
  }

  // ==========================================================================
  // STEP 2: UPLOAD PHOTO TO FIREBASE STORAGE
  // ==========================================================================

  Future<String?> uploadPhoto(File photoFile) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      print('📤 Uploading photo to Firebase Storage...');

      final fileName = 'kyc_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('kyc_photos/$userId/$fileName');

      final uploadTask = await ref.putFile(photoFile);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      print('✅ Photo uploaded: $downloadUrl');

      updateFormData('photo_url', downloadUrl);

      return downloadUrl;
    } catch (e) {
      print('❌ Error uploading photo: $e');
      state = state.copyWith(
        error: 'Failed to upload photo: ${e.toString()}',
      );
      return null;
    }
  }

  // ==========================================================================
  // STEP 3: UPGRADE TO TIER-1 (KYC + Virtual Account)
  // ==========================================================================

  Future<bool> upgradeToTier1() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      // Validate required fields
      final dob = state.formData['dob'];
      final street = state.formData['street'];
      final city = state.formData['city'];
      final stateField = state.formData['state'];
      final postalCode = state.formData['postal_code'];
      final bvn = state.formData['bvn'];
      final photoUrl = state.formData['photo_url'];

      if (dob == null ||
          street == null ||
          city == null ||
          stateField == null ||
          postalCode == null ||
          bvn == null) {
        throw Exception('Missing required fields for Tier-1 upgrade');
      }

      print('📞 Calling upgradePayscribeToTier1...');

      final result =
          await _functions.httpsCallable('upgradePayscribeToTier1').call({
        'dob': dob,
        'address': {
          'street': street,
          'city': city,
          'state': stateField,
          'country': 'NG',
          'postal_code': postalCode,
        },
        'identification_type': 'BVN',
        'identification_number': bvn,
        if (photoUrl != null) 'photo_url': photoUrl,
      });

      print('✅ Tier-1 upgrade response: ${result.data}');

      if (result.data['success'] == true) {
        VirtualAccountData? virtualAccount;

        if (result.data['virtual_account'] != null) {
          virtualAccount =
              VirtualAccountData.fromJson(result.data['virtual_account']);
        }

        state = state.copyWith(
          isLoading: false,
          tier: result.data['tier'] ?? 'tier1',
          virtualAccount: virtualAccount,
        );

        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result.data['error'] ?? 'Failed to upgrade to Tier-1',
        );
        return false;
      }
    } catch (e) {
      print('❌ Error upgrading to Tier-1: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to upgrade account: ${e.toString()}',
      );
      return false;
    }
  }

  // ==========================================================================
  // COMPLETE ONBOARDING
  // ==========================================================================

  Future<bool> completeOnboarding() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      print('💾 Marking onboarding as complete...');

      await _firestore.collection('users').doc(userId).update({
        'has_completed_onboarding': true,
        'updated_at': FieldValue.serverTimestamp(),
      });

      print('✅ Onboarding marked as complete');

      state = state.copyWith(currentStep: OnboardingStep.complete);

      return true;
    } catch (e) {
      print('❌ Error completing onboarding: $e');
      state = state.copyWith(
        error: 'Failed to complete onboarding: ${e.toString()}',
      );
      return false;
    }
  }

  // ==========================================================================
  // CHECK ONBOARDING STATUS
  // ==========================================================================

  Future<bool> checkOnboardingStatus() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final userDoc = await _firestore.collection('users').doc(userId).get();
      final hasCompleted = userDoc.data()?['has_completed_onboarding'] ?? false;

      return hasCompleted;
    } catch (e) {
      print('❌ Error checking onboarding status: $e');
      return false;
    }
  }

  // ==========================================================================
  // RESET STATE
  // ==========================================================================

  void reset() {
    state = OnboardingState();
  }
}
