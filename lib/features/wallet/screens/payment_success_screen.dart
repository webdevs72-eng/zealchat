import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/navigation_helper.dart';
import '../models/checkout_transaction.dart';
import '../providers/checkout_providers.dart';
import '../providers/wallet_providers.dart';

/// Screen shown after payment completion (success or pending)
class PaymentSuccessScreen extends ConsumerStatefulWidget {
  final String transactionId;

  const PaymentSuccessScreen({
    super.key,
    required this.transactionId,
  });

  @override
  ConsumerState<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends ConsumerState<PaymentSuccessScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh wallet balance when screen loads
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        ref.invalidate(accountBalanceProvider);
        ref.invalidate(walletTransactionsProvider);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final transactionAsync = ref.watch(checkoutTransactionProvider(widget.transactionId));

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111827) : const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1F2937) : Colors.white,
        title: const Text('Payment Status'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => _goToWallet(context),
        ),
        elevation: 0,
      ),
      body: transactionAsync.when(
        data: (transaction) {
          if (transaction == null) {
            return _buildNotFound(context, isDark);
          }
          return _buildTransactionStatus(context, isDark, transaction);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _buildError(context, isDark, error.toString()),
      ),
    );
  }

  /// Build transaction status content
  Widget _buildTransactionStatus(BuildContext context, bool isDark, CheckoutTransaction transaction) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Status icon
          _buildStatusIcon(transaction.status),
          const SizedBox(height: 24),

          // Status title
          Text(
            _getStatusTitle(transaction.status),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Status message
          Text(
            _getStatusMessage(transaction.status),
            style: TextStyle(
              fontSize: 14,
              color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),

          // Transaction details card
          _buildDetailsCard(context, isDark, transaction),
          const SizedBox(height: 24),

          // Action buttons
          _buildActionButtons(context, isDark, transaction),
        ],
      ),
    );
  }

  /// Build status icon
  Widget _buildStatusIcon(String status) {
    IconData icon;
    Color backgroundColor;
    Color iconColor;

    switch (status) {
      case 'success':
        icon = Icons.check_circle;
        backgroundColor = const Color(0xFF10B981).withOpacity(0.1);
        iconColor = const Color(0xFF10B981);
        break;
      case 'pending':
        icon = Icons.access_time;
        backgroundColor = const Color(0xFFF59E0B).withOpacity(0.1);
        iconColor = const Color(0xFFF59E0B);
        break;
      case 'failed':
        icon = Icons.error;
        backgroundColor = const Color(0xFFEF4444).withOpacity(0.1);
        iconColor = const Color(0xFFEF4444);
        break;
      default:
        icon = Icons.help_outline;
        backgroundColor = const Color(0xFF6B7280).withOpacity(0.1);
        iconColor = const Color(0xFF6B7280);
    }

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 50,
        color: iconColor,
      ),
    );
  }

  /// Get status title
  String _getStatusTitle(String status) {
    switch (status) {
      case 'success':
        return 'Payment Successful!';
      case 'pending':
        return 'Payment Pending';
      case 'failed':
        return 'Payment Failed';
      default:
        return 'Unknown Status';
    }
  }

  /// Get status message
  String _getStatusMessage(String status) {
    switch (status) {
      case 'success':
        return 'Your wallet has been credited successfully';
      case 'pending':
        return 'We\'re processing your payment. This may take a few moments.';
      case 'failed':
        return 'Your payment could not be processed. Please try again.';
      default:
        return 'Unable to determine payment status';
    }
  }

  /// Build transaction details card
  Widget _buildDetailsCard(BuildContext context, bool isDark, CheckoutTransaction transaction) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        children: [
          _DetailRow(
            isDark: isDark,
            label: 'Amount',
            value: '₦${transaction.amount.toStringAsFixed(2)}',
            isHighlighted: true,
          ),
          const SizedBox(height: 16),
          _DetailRow(
            isDark: isDark,
            label: 'Reference',
            value: transaction.reference,
          ),
          const SizedBox(height: 16),
          _DetailRow(
            isDark: isDark,
            label: 'Status',
            value: transaction.status.toUpperCase(),
            valueColor: _getStatusColor(transaction.status),
          ),
          const SizedBox(height: 16),
          _DetailRow(
            isDark: isDark,
            label: 'Date',
            value: _formatDate(transaction.createdAt),
          ),
          if (transaction.completedAt != null) ...[
            const SizedBox(height: 16),
            _DetailRow(
              isDark: isDark,
              label: 'Completed At',
              value: _formatDate(transaction.completedAt!),
            ),
          ],
        ],
      ),
    );
  }

  /// Build action buttons
  Widget _buildActionButtons(BuildContext context, bool isDark, CheckoutTransaction transaction) {
    return Column(
      children: [
        // Primary action based on status
        if (transaction.status == 'pending')
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text(
                'Check Status',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              onPressed: () => _refreshStatus(transaction.id),
            ),
          ),
        
        if (transaction.status == 'success')
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.account_balance_wallet, color: Colors.white),
              label: const Text(
                'Go to Wallet',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              onPressed: () => _goToWallet(context),
            ),
          ),
        
        if (transaction.status == 'failed')
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.replay, color: Colors.white),
              label: const Text(
                'Try Again',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              onPressed: () => _goToWallet(context),
            ),
          ),
        
        const SizedBox(height: 12),
        
        // Secondary action
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              side: BorderSide(
                color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
              ),
            ),
            icon: const Icon(Icons.history),
            label: const Text(
              'View Transaction History',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => _goToWallet(context),
          ),
        ),
      ],
    );
  }

  /// Build not found state
  Widget _buildNotFound(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 16),
            Text(
              'Transaction Not Found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We couldn\'t find this transaction',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _goToWallet(context),
              child: const Text('Go to Wallet'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build error state
  Widget _buildError(BuildContext context, bool isDark, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Error Loading Transaction',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: const TextStyle(fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _goToWallet(context),
              child: const Text('Go to Wallet'),
            ),
          ],
        ),
      ),
    );
  }

  /// Get status color
  Color _getStatusColor(String status) {
    switch (status) {
      case 'success':
        return const Color(0xFF10B981);
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'failed':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }

  /// Format date
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  /// Refresh transaction status
  Future<void> _refreshStatus(String transactionId) async {
    // Invalidate to force refresh
    ref.invalidate(checkoutTransactionProvider(transactionId));
    
    // Also refresh wallet balance
    ref.invalidate(accountBalanceProvider);
    ref.invalidate(walletTransactionsProvider);
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Refreshing status...'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Navigate to wallet
  void _goToWallet(BuildContext context) {
    // Pop until we reach the wallet screen or use navigation
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Detail row widget
class _DetailRow extends StatelessWidget {
  final bool isDark;
  final String label;
  final String value;
  final Color? valueColor;
  final bool isHighlighted;

  const _DetailRow({
    required this.isDark,
    required this.label,
    required this.value,
    this.valueColor,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isHighlighted ? 18 : 14,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? (isDark ? Colors.white : Colors.black87),
          ),
        ),
      ],
    );
  }
}
