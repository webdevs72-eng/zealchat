import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/checkout_transaction.dart';
import '../providers/checkout_providers.dart';
import '../screens/checkout_webview_screen.dart';

/// Widget to display pending checkout transactions
/// Allows users to resume payment for unexpired transactions
class PendingCheckoutsWidget extends ConsumerWidget {
  final bool isDark;

  const PendingCheckoutsWidget({
    super.key,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingTransactions = ref.watch(pendingCheckoutTransactionsProvider);

    return pendingTransactions.when(
      data: (transactions) {
        if (transactions.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.pending_actions,
                    size: 20,
                    color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Pending Payments',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${transactions.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final transaction = transactions[index];
                return _PendingCheckoutCard(
                  transaction: transaction,
                  isDark: isDark,
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (error, stack) {
        print('🔴 [PendingCheckoutsWidget] Error: $error');
        return const SizedBox.shrink();
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Card widget for a single pending checkout transaction
class _PendingCheckoutCard extends StatelessWidget {
  final CheckoutTransaction transaction;
  final bool isDark;

  const _PendingCheckoutCard({
    required this.transaction,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final timeLeft = transaction.expiresAt.difference(DateTime.now());
    final isExpiringSoon = timeLeft.inMinutes < 10;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isExpiringSoon
              ? Colors.orange.withOpacity(0.3)
              : (isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB)),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _resumePayment(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Amount and Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '₦${_formatAmount(transaction.amount)}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Wallet Funding',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.orange.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.pending,
                          size: 14,
                          color: Colors.orange,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Pending',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Divider
              Divider(
                color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
                height: 1,
              ),
              const SizedBox(height: 12),

              // Transaction details
              _DetailRow(
                icon: Icons.tag,
                label: 'Reference',
                value: transaction.reference,
                isDark: isDark,
              ),
              const SizedBox(height: 8),
              _DetailRow(
                icon: Icons.access_time,
                label: 'Created',
                value: _formatDateTime(transaction.createdAt),
                isDark: isDark,
              ),
              const SizedBox(height: 8),
              _DetailRow(
                icon: isExpiringSoon ? Icons.warning_amber : Icons.schedule,
                label: 'Expires in',
                value: _formatTimeLeft(timeLeft),
                isDark: isDark,
                valueColor: isExpiringSoon ? Colors.orange : null,
              ),
              const SizedBox(height: 16),

              // Resume Payment button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _resumePayment(context),
                  icon: const Icon(Icons.payment, size: 18, color: Colors.white),
                  label: const Text(
                    'Resume Payment',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Resume payment by opening the checkout URL
  void _resumePayment(BuildContext context) {
    print('🔄 [PendingCheckout] Resuming payment: ${transaction.reference}');
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CheckoutWebViewScreen(
          checkoutUrl: transaction.checkoutUrl,
          transactionId: transaction.id,
          reference: transaction.reference,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  /// Format amount with commas
  String _formatAmount(double amount) {
    return amount.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }

  /// Format date and time
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final transactionDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (transactionDate == today) {
      return 'Today ${DateFormat.jm().format(dateTime)}';
    } else if (transactionDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${DateFormat.jm().format(dateTime)}';
    } else {
      return DateFormat('MMM d, y • h:mm a').format(dateTime);
    }
  }

  /// Format time left until expiration
  String _formatTimeLeft(Duration timeLeft) {
    if (timeLeft.isNegative) {
      return 'Expired';
    }

    final hours = timeLeft.inHours;
    final minutes = timeLeft.inMinutes % 60;

    if (hours > 0) {
      return '$hours hr ${minutes} min';
    } else {
      return '$minutes min';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Detail row widget
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
        ),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? (isDark ? Colors.white : Colors.black87),
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
