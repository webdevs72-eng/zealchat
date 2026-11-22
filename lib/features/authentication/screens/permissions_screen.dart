import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/utils/logger.dart';

/// Screen to request critical permissions after login
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool _isRequesting = false;

  Future<void> _requestContactsPermission() async {
    setState(() => _isRequesting = true);
    
    try {
      final success = await ContactsService.instance.initialize();
      
      if (mounted) {
        if (success) {
          appLogger.i('✅ Contacts permission granted');
          // Navigate to chats
          context.go('/chats');
        } else {
          // Permission denied - still navigate but show warning
          appLogger.w('⚠️ Contacts permission denied');
          _showPermissionDeniedDialog();
        }
      }
    } catch (e) {
      appLogger.e('Error requesting contacts permission: $e');
      if (mounted) {
        context.go('/chats'); // Navigate anyway
      }
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
      }
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contacts Permission'),
        content: const Text(
          'ZealChat works best with contacts access to show contact names. '
          'You can enable this later in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/chats');
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  void _skipForNow() {
    context.go('/chats');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: AppColors.gradientPrimary,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Icon(
                  Icons.contacts_rounded,
                  size: 60,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              
              // Title
              Text(
                'Access Your Contacts',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              
              // Description
              Text(
                'ZealChat uses your contacts to help you find friends and show their names in chats.',
                style: TextStyle(
                  fontSize: 16,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              
              // Benefits
              _buildBenefit(
                icon: Icons.person_search_rounded,
                text: 'See contact names in chats',
                isDark: isDark,
              ),
              const SizedBox(height: 12),
              _buildBenefit(
                icon: Icons.phone_rounded,
                text: 'View phone numbers if not saved',
                isDark: isDark,
              ),
              const SizedBox(height: 12),
              _buildBenefit(
                icon: Icons.speed_rounded,
                text: 'Find friends faster',
                isDark: isDark,
              ),
              const SizedBox(height: 48),
              
              // Grant Permission Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isRequesting ? null : _requestContactsPermission,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isRequesting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Grant Permission',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Skip Button
              TextButton(
                onPressed: _isRequesting ? null : _skipForNow,
                child: Text(
                  'Skip for now',
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Privacy note
              Text(
                'Your contacts are only stored on your device and never uploaded to our servers.',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.textTertiaryDark : AppColors.textHint,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefit({
    required IconData icon,
    required String text,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
