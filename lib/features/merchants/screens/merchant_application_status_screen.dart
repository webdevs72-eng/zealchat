import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../merchants/models/merchant.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../../merchants/screens/merchant_application_screen.dart';

class MerchantApplicationStatusScreen extends ConsumerWidget {
  const MerchantApplicationStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final merchantAsync = ref.watch(currentMerchantProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Status'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: merchantAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text('Error loading application status',
                  style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(currentMerchantProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (merchant) {
          if (merchant == null) {
            return _buildNoApplicationView(context, isDark);
          }

          return _buildApplicationStatusView(context, isDark, merchant);
        },
      ),
    );
  }

  Widget _buildNoApplicationView(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.storefront_outlined,
                size: 60,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Application Found',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You haven\'t submitted a merchant application yet.',
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/profile/merchant/apply'),
                icon: const Icon(Icons.add_business),
                label: const Text('Apply to Become a Merchant'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationStatusView(
    BuildContext context,
    bool isDark,
    Merchant merchant,
  ) {
    final statusInfo = _getStatusInfo(merchant.status);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status Card
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: statusInfo.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    statusInfo.icon,
                    size: 64,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    statusInfo.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    statusInfo.subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (merchant.status == MerchantStatus.rejected ||
                      merchant.status == MerchantStatus.suspended) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Reason: ${merchant.rejectionReason ?? merchant.vacationMessage ?? 'No reason provided'}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Business Details Card
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Business Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow('Business Name', merchant.businessName, isDark),
                  if (merchant.businessDescription != null &&
                      merchant.businessDescription!.isNotEmpty)
                    _buildDetailRow(
                        'Description', merchant.businessDescription!, isDark),
                  if (merchant.businessAddress != null &&
                      merchant.businessAddress!.isNotEmpty)
                    _buildDetailRow('Address', merchant.businessAddress!, isDark),
                  if (merchant.businessEmail != null &&
                      merchant.businessEmail!.isNotEmpty)
                    _buildDetailRow('Email', merchant.businessEmail!, isDark),
                  if (merchant.businessPhone != null &&
                      merchant.businessPhone!.isNotEmpty)
                    _buildDetailRow('Phone', merchant.businessPhone!, isDark),
                  const Divider(),
                  _buildDetailRow(
                      'Submitted',
                      _formatDate(merchant.submittedAt ?? merchant.createdAt),
                      isDark),
                  if (merchant.reviewedAt != null)
                    _buildDetailRow(
                        'Reviewed', _formatDate(merchant.reviewedAt!), isDark),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action Buttons based on status
          _buildActionButtons(context, isDark, merchant),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    bool isDark,
    Merchant merchant,
  ) {
    switch (merchant.status) {
      case MerchantStatus.pending:
      case MerchantStatus.pendingVerification:
      case MerchantStatus.underReview:
        return Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  // Show detailed status dialog
                  _showStatusDialog(context, merchant);
                },
                icon: const Icon(Icons.info_outline),
                label: const Text('View Details'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your application is being reviewed. You\'ll receive a notification once a decision is made.',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        );

      case MerchantStatus.rejected:
      case MerchantStatus.suspended:
        return Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/profile/merchant/apply'),
                icon: const Icon(Icons.refresh),
                label: const Text('Re-apply'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You can submit a new application with updated information.',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        );

      case MerchantStatus.approved:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => context.push('/profile/merchant/dashboard'),
            icon: const Icon(Icons.dashboard),
            label: const Text('Go to Merchant Dashboard'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        );

      default:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => context.push('/profile/merchant/apply'),
            icon: const Icon(Icons.add_business),
            label: const Text('Apply to Become a Merchant'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        );
    }
  }

  void _showStatusDialog(BuildContext context, Merchant merchant) {
    final statusInfo = _getStatusInfo(merchant.status);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(statusInfo.icon, color: statusInfo.gradientColors[0]),
            const SizedBox(width: 8),
            Text(statusInfo.title),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: ${merchant.status.toJson()}'),
            const SizedBox(height: 8),
            Text('Submitted: ${_formatDate(merchant.submittedAt ?? merchant.createdAt)}'),
            if (merchant.reviewedAt != null)
              Text('Reviewed: ${_formatDate(merchant.reviewedAt!)}'),
            if (merchant.rejectionReason != null &&
                merchant.rejectionReason!.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Admin Notes:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(merchant.rejectionReason!),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  _StatusInfo _getStatusInfo(MerchantStatus status) {
    switch (status) {
      case MerchantStatus.pending:
      case MerchantStatus.pendingVerification:
      case MerchantStatus.underReview:
        return _StatusInfo(
          title: 'Application Under Review',
          subtitle: 'Our team is reviewing your application',
          icon: Icons.pending_outlined,
          gradientColors: [Colors.orange[400]!, Colors.orange[600]!],
        );
      case MerchantStatus.approved:
        return _StatusInfo(
          title: 'Application Approved!',
          subtitle: 'Welcome to ZealChat Marketplace',
          icon: Icons.check_circle_outlined,
          gradientColors: [Colors.green[400]!, Colors.green[600]!],
        );
      case MerchantStatus.rejected:
        return _StatusInfo(
          title: 'Application Rejected',
          subtitle: 'Your application was not approved',
          icon: Icons.cancel_outlined,
          gradientColors: [Colors.red[400]!, Colors.red[600]!],
        );
      case MerchantStatus.suspended:
        return _StatusInfo(
          title: 'Account Suspended',
          subtitle: 'Your merchant account has been suspended',
          icon: Icons.block_outlined,
          gradientColors: [Colors.red[400]!, Colors.red[600]!],
        );
      default:
        return _StatusInfo(
          title: 'Unknown Status',
          subtitle: 'Please contact support',
          icon: Icons.help_outline,
          gradientColors: [Colors.grey[400]!, Colors.grey[600]!],
        );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _StatusInfo {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;

  _StatusInfo({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
  });
}