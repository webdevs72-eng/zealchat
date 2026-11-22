import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';

class TransactionReviewModal extends StatefulWidget {
  final String transactionId;
  final Map<String, dynamic> transactionData;

  const TransactionReviewModal({
    super.key,
    required this.transactionId,
    required this.transactionData,
  });

  @override
  State<TransactionReviewModal> createState() => _TransactionReviewModalState();
}

class _TransactionReviewModalState extends State<TransactionReviewModal> {
  final TextEditingController _noteController = TextEditingController();
  bool _isProcessing = false;
  bool _showRawResponse = false;
  final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 2);
  final dateFormat = DateFormat('MMM d, y • h:mm a');

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.bgDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Transaction Review',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'ID: ${widget.transactionId.substring(0, 16)}...',
                            style: TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBasicInfo(isDark),
                      const SizedBox(height: 24),
                      _buildPayscribeInfo(isDark),
                      const SizedBox(height: 24),
                      _buildResolutionSection(isDark),
                    ],
                  ),
                ),
              ),

              // Action Buttons
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      offset: const Offset(0, -2),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isProcessing ? null : () => _rejectTransaction(context),
                            icon: const Icon(Icons.close),
                            label: const Text('Reject & Refund'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isProcessing ? null : () => _approveTransaction(context),
                            icon: const Icon(Icons.check),
                            label: const Text('Approve'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_isProcessing) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBasicInfo(bool isDark) {
    final category = widget.transactionData['category'] ?? 'unknown';
    final provider = widget.transactionData['provider'] ?? '';
    final recipient = widget.transactionData['recipient'] ?? '';
    final amount = (widget.transactionData['amount'] as num?)?.toDouble() ?? 0;
    final totalCharged = (widget.transactionData['total_charged'] as num?)?.toDouble() ?? 0;
    final userId = widget.transactionData['user_id'] ?? '';
    final createdAt = (widget.transactionData['created_at'] as Timestamp?)?.toDate();
    final metadata = widget.transactionData['metadata'] as Map<String, dynamic>?;
    final zealPointsUsed = metadata?['zealpoints_used'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transaction Details',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        _buildInfoRow('Category', _getCategoryName(category), isDark),
        _buildInfoRow('Provider', provider.toUpperCase(), isDark),
        _buildInfoRow('Recipient', recipient, isDark),
        _buildInfoRow('Amount', currencyFormat.format(amount), isDark),
        _buildInfoRow('Total Charged', currencyFormat.format(totalCharged), isDark),
        if (zealPointsUsed > 0)
          _buildInfoRow('ZealPoints Used', '$zealPointsUsed points', isDark),
        _buildInfoRow('User ID', userId.substring(0, 20) + '...', isDark),
        _buildInfoRow('Created', createdAt != null ? dateFormat.format(createdAt) : 'Unknown', isDark),
      ],
    );
  }

  Widget _buildPayscribeInfo(bool isDark) {
    final payscribeStatus = widget.transactionData['payscribe_status'] ?? 'unknown';
    final payscribeMessage = widget.transactionData['payscribe_message'] ?? '';
    final payscribeRef = widget.transactionData['payscribe_reference'] ?? '';
    final rawResponse = widget.transactionData['payscribe_raw_response'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payscribe Response',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Unrecognized Status',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildInfoRow('Status', '"$payscribeStatus"', isDark, isHighlight: true),
              if (payscribeMessage.isNotEmpty)
                _buildInfoRow('Message', payscribeMessage, isDark),
              if (payscribeRef.isNotEmpty)
                _buildInfoRow('Reference', payscribeRef, isDark),
            ],
          ),
        ),
        if (rawResponse != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _showRawResponse = !_showRawResponse;
              });
            },
            icon: Icon(_showRawResponse ? Icons.visibility_off : Icons.visibility),
            label: Text(_showRawResponse ? 'Hide' : 'View Raw JSON Response'),
          ),
          if (_showRawResponse) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                const JsonEncoder.withIndent('  ').convert(rawResponse),
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: isDark ? Colors.grey[300] : Colors.grey[800],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildResolutionSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Resolution Notes (Optional)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _noteController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Add notes about your decision (e.g., "Verified with Payscribe support")',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark, {bool isHighlight = false}) {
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
                fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                color: isHighlight ? Colors.orange : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getCategoryName(String category) {
    switch (category) {
      case 'airtime': return 'Airtime Top-Up';
      case 'data': return 'Data Purchase';
      case 'cable_tv': return 'Cable TV';
      case 'electricity': return 'Electricity';
      default: return category.toUpperCase();
    }
  }

  Future<void> _approveTransaction(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Transaction?'),
        content: const Text(
          'This will mark the transaction as completed, award ZealPoints, '
          'and send a success notification to the user. Money will NOT be refunded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isProcessing = true);

    try {
      final callable = FirebaseFunctions.instance.httpsCallable('approveTransaction');
      final result = await callable.call({
        'transaction_id': widget.transactionId,
        'resolution_note': _noteController.text.trim().isNotEmpty 
            ? _noteController.text.trim() 
            : null,
      });

      if (result.data['success'] == true) {
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Transaction approved successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception(result.data['message'] ?? 'Approval failed');
      }
    } catch (e) {
      appLogger.e('Error approving transaction: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _rejectTransaction(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Transaction?'),
        content: const Text(
          'This will mark the transaction as failed, refund the wallet balance, '
          'refund ZealPoints, and send a refund notification to the user.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reject & Refund'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isProcessing = true);

    try {
      final callable = FirebaseFunctions.instance.httpsCallable('rejectTransaction');
      final result = await callable.call({
        'transaction_id': widget.transactionId,
        'resolution_note': _noteController.text.trim().isNotEmpty 
            ? _noteController.text.trim() 
            : null,
      });

      if (result.data['success'] == true) {
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('✅ Transaction rejected and refunded'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        throw Exception(result.data['message'] ?? 'Rejection failed');
      }
    } catch (e) {
      appLogger.e('Error rejecting transaction: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
}
