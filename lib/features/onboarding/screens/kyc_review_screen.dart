import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/onboarding_provider.dart';

class KycReviewScreen extends ConsumerWidget {
  const KycReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onboardingState = ref.watch(onboardingProvider);
    final onboardingNotifier = ref.read(onboardingProvider.notifier);
    final formData = onboardingState.formData;

    // Fetch user data from Firestore to populate missing fields
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Your Information'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onboardingState.isLoading
              ? null
              : () {
                  onboardingNotifier.previousStep();
                },
        ),
      ),
      body: SafeArea(
        child: userId == null
            ? const Center(child: Text('User not authenticated'))
            : StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .snapshots(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final rawData = userSnapshot.data!.data();
                  final userData = rawData != null 
                      ? Map<String, dynamic>.from(rawData as Map)
                      : null;
                  
                  // Merge Firestore data with form data
                  final firstName = formData['first_name'] ?? userData?['firstName'] ?? 'N/A';
                  final lastName = formData['last_name'] ?? userData?['lastName'] ?? 'N/A';
                  final email = formData['email'] ?? userData?['email'] ?? 'N/A';
                  final phone = formData['phone'] ?? userData?['phone'] ?? userData?['phoneNumber'] ?? 'N/A';

                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 20),

                              // Title
                              Text(
                                'Review your details',
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black87,
                                    ),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                'Please check all information is correct before submitting',
                                style: TextStyle(
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),

                              const SizedBox(height: 32),

                              // Personal Information
                              _buildSection(
                                context,
                                isDark,
                                'Personal Information',
                                [
                                  _buildInfoRow(isDark, 'First Name', firstName),
                                  _buildInfoRow(isDark, 'Last Name', lastName),
                                  _buildInfoRow(isDark, 'Email', email),
                                  _buildInfoRow(isDark, 'Phone', phone),
                                  _buildInfoRow(isDark, 'Date of Birth', formData['dob'] ?? 'N/A'),
                                ],
                                onEdit: () {
                                  onboardingNotifier.goToStep(OnboardingStep.profile);
                                },
                              ),

                              const SizedBox(height: 20),

                              // Address
                              _buildSection(
                                context,
                                isDark,
                                'Address',
                                [
                                  _buildInfoRow(isDark, 'Street', formData['street'] ?? 'N/A'),
                                  _buildInfoRow(isDark, 'City', formData['city'] ?? 'N/A'),
                                  _buildInfoRow(isDark, 'State', formData['state'] ?? 'N/A'),
                                  _buildInfoRow(isDark, 'Postal Code', formData['postal_code'] ?? 'N/A'),
                                ],
                                onEdit: () {
                                  onboardingNotifier.goToStep(OnboardingStep.kycAddress);
                                },
                              ),

                              const SizedBox(height: 20),

                              // Verification
                              _buildSection(
                                context,
                                isDark,
                                'Verification',
                                [
                                  _buildInfoRow(isDark, 'BVN', _maskBvn(formData['bvn'] ?? '')),
                                  _buildInfoRow(
                                    isDark,
                                    'Photo',
                                    formData['photo_url'] != null ? 'Uploaded ✓' : 'Not uploaded',
                                  ),
                                ],
                                onEdit: () {
                                  onboardingNotifier.goToStep(OnboardingStep.kycBvn);
                                },
                              ),

                              const SizedBox(height: 32),

                              // Info Box
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark 
                                      ? Colors.blue.shade900.withOpacity(0.2)
                                      : Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isDark ? Colors.blue.shade700 : Colors.blue.shade200,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.info_outline, 
                                      color: isDark ? Colors.blue.shade300 : Colors.blue.shade700,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'By submitting, you agree that the information provided is accurate and authorize us to verify your identity with the relevant authorities.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark ? Colors.blue.shade200 : Colors.blue.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              if (onboardingState.error != null) ...[
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark 
                                        ? Colors.red.shade900.withOpacity(0.3)
                                        : Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.error_outline, 
                                        color: isDark ? Colors.red.shade400 : Colors.red.shade700,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          onboardingState.error!,
                                          style: TextStyle(
                                            color: isDark ? Colors.red.shade400 : Colors.red.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Bottom Button
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1F2937) : Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, -5),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: onboardingState.isLoading
                              ? null
                              : () async {
                                  final success = await onboardingNotifier.upgradeToTier1();
                                  if (success && context.mounted) {
                                    onboardingNotifier.goToStep(OnboardingStep.success);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: onboardingState.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Submit & Get Virtual Account',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    bool isDark,
    String title,
    List<Widget> children, {
    VoidCallback? onEdit,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(bool isDark, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _maskBvn(String bvn) {
    if (bvn.length != 11) return bvn;
    return '${bvn.substring(0, 3)}****${bvn.substring(7)}';
  }
}
