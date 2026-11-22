// Wallet Transaction Detail Screen
// Shows detailed information for wallet transactions (deposits, withdrawals, transfers)
// MATCHES EXACT DESIGN OF AIRTIME BILL RECEIPT FOR CONSISTENCY

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:ui' as ui;
import 'dart:io';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/navigation_helper.dart';

class WalletTransactionDetailScreen extends ConsumerStatefulWidget {
  final String transactionId;

  const WalletTransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  @override
  ConsumerState<WalletTransactionDetailScreen> createState() => _WalletTransactionDetailScreenState();
}

class _WalletTransactionDetailScreenState extends ConsumerState<WalletTransactionDetailScreen> {
  bool _isSharing = false;
  final GlobalKey _receiptKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    appLogger.i('Wallet transaction receipt initialized: ${widget.transactionId}');
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _getTransactionStream() {
    return FirebaseFirestore.instance
        .collection('wallet_transactions')
        .doc(widget.transactionId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: const Text('Transaction Receipt'),
        actions: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _getTransactionStream(),
            builder: (context, snapshot) {
              final hasData = snapshot.hasData && snapshot.data!.exists;
              return hasData
                  ? _isSharing
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.share_rounded),
                          onPressed: _shareReceiptAsImage,
                        )
                  : const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _getTransactionStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildErrorState(
              'Failed to load transaction: ${snapshot.error}',
              isDark,
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return _buildErrorState('Transaction not found', isDark);
          }

          final transaction = snapshot.data!.data()!;
          return _buildReceipt(isDark, transaction);
        },
      ),
    );
  }

  Widget _buildErrorState(String error, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.red,
          ),
          const SizedBox(height: 16),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceipt(bool isDark, Map<String, dynamic> transaction) {
    final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦');
    final dateFormat = DateFormat('MMM dd, yyyy • hh:mm a');
    
    // Parse transaction data
    final status = transaction['status'] as String? ?? 'completed';
    final type = transaction['type'] as String? ?? 'transaction';
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final description = transaction['description'] as String? ?? 'No description';
    final reference = transaction['reference'] as String?;
    final source = transaction['source'] as String? ?? 'wallet';
    final metadata = transaction['metadata'] as Map<String, dynamic>? ?? {};
    final createdAt = (transaction['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();

    // Determine if credit or debit
    final isCredit = type.toLowerCase().contains('credit') ||
        type.toLowerCase().contains('refund') ||
        type.toLowerCase().contains('received') ||
        type.toLowerCase().contains('reversal') ||
        type.toLowerCase().contains('deposit');

    // Determine status type
    final statusLower = status.toLowerCase();
    final isSuccess = statusLower == 'completed' || statusLower == 'success';
    final isPending = statusLower == 'pending' || statusLower == 'processing';
    
    // Get transaction title
    String transactionTitle = _getTransactionTitle(source, type, isCredit);
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Wrap only the receipt content for screenshot
          RepaintBoundary(
            key: _receiptKey,
            child: Container(
              color: isDark ? AppColors.bgDark : AppColors.bgLight,
              child: Column(
                children: [
                  // Status Header (EXACT MATCH WITH AIRTIME)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: isSuccess 
                          ? Colors.green.withOpacity(0.1)
                          : isPending
                              ? Colors.orange.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSuccess 
                            ? Colors.green.withOpacity(0.3)
                            : isPending
                                ? Colors.orange.withOpacity(0.3)
                                : Colors.red.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          isSuccess ? Icons.check_circle : isPending ? Icons.pending : Icons.error,
                          size: 64,
                          color: isSuccess ? Colors.green : isPending ? Colors.orange : Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isSuccess 
                              ? 'Transaction Successful' 
                              : isPending 
                                  ? 'Transaction Processing'
                                  : 'Transaction Failed',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isSuccess ? Colors.green : isPending ? Colors.orange : Colors.red,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          currencyFormat.format(amount),
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          transactionTitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                        if (isPending) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.withOpacity(0.5)),
                            ),
                            child: Text(
                              'Your transaction is being processed.\nYou\'ll be notified once complete.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.orange[900],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Transaction Details Card (EXACT MATCH WITH AIRTIME)
                  Card(
                    elevation: 0,
                    color: isDark ? AppColors.cardDark : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Transaction Details',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          _ReceiptRow('Transaction ID', widget.transactionId),
                          if (reference != null)
                            _ReceiptRow('Reference', reference),
                          
                          _ReceiptRow('Type', _formatType(type)),
                          _ReceiptRow('Description', description),
                          
                          // Transfer-specific details from metadata
                          ..._buildTransferDetails(metadata, isCredit),
                          
                          _ReceiptRow('Amount', currencyFormat.format(amount)),
                          
                          _ReceiptRow('Status', status.toUpperCase()),
                          _ReceiptRow('Date', dateFormat.format(createdAt)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Footer Branding
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Powered by ',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey[500] : Colors.grey[600],
                          ),
                        ),
                        Text(
                          'ZealChat',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action Buttons (NOT included in screenshot) - EXACT MATCH WITH AIRTIME
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSharing ? null : _forwardReceipt,
                  icon: const Icon(Icons.forward_rounded),
                  label: const Text('Forward'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => context.go('/wallet'),
                  icon: const Icon(Icons.account_balance_wallet_rounded),
                  label: const Text('Back to Wallet'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Support Info (NOT included in screenshot) - EXACT MATCH WITH AIRTIME
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.3),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(height: 8),
                Text(
                  'Need Help?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Contact our support team if you have any issues with this transaction.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTransactionTitle(String source, String type, bool isCredit) {
    // Handle chat transfers specially
    if (source.toLowerCase() == 'chat_transfer') {
      return isCredit ? 'Money Received' : 'Money Sent';
    }
    
    // Other sources
    switch (source.toLowerCase()) {
      case 'deposit':
      case 'fund_wallet':
        return 'Wallet Funding';
      case 'withdrawal':
        return 'Withdrawal';
      case 'refund':
        return 'Refund';
      case 'reversal':
        return 'Transaction Reversal';
      case 'airtime':
        return 'Airtime Purchase';
      case 'data':
        return 'Data Purchase';
      case 'bill_payment':
        return 'Bill Payment';
      default:
        return isCredit ? 'Credit Transaction' : 'Debit Transaction';
    }
  }

  String _formatType(String type) {
    // Convert type to proper case
    return type.split('_').map((word) => 
      word.isEmpty ? '' : '${word[0].toUpperCase()}${word.substring(1)}'
    ).join(' ');
  }

  List<Widget> _buildTransferDetails(Map<String, dynamic> metadata, bool isCredit) {
    final rows = <Widget>[];
    
    if (isCredit) {
      // Money received - show sender info
      final senderName = metadata['sender_name'] as String?;
      final senderId = metadata['sender_id'] as String?;
      final note = metadata['note'] as String?;
      
      if (senderName != null) {
        rows.add(_ReceiptRow('From', senderName));
      } else if (senderId != null) {
        rows.add(_ReceiptRow('Sender ID', senderId));
      }
      
      if (note != null && note.isNotEmpty) {
        rows.add(_ReceiptRow('Note', note));
      }
    } else {
      // Money sent - show recipient info
      final recipientName = metadata['recipient_name'] as String?;
      final recipientId = metadata['recipient_id'] as String?;
      final note = metadata['note'] as String?;
      
      if (recipientName != null) {
        rows.add(_ReceiptRow('To', recipientName));
      } else if (recipientId != null) {
        rows.add(_ReceiptRow('Recipient ID', recipientId));
      }
      
      if (note != null && note.isNotEmpty) {
        rows.add(_ReceiptRow('Note', note));
      }
    }
    
    return rows;
  }

  Future<void> _shareReceiptAsImage() async {
    setState(() {
      _isSharing = true;
    });

    try {
      // Wait for the next frame to ensure widget is rendered
      await Future.delayed(const Duration(milliseconds: 100));

      // Find the render object
      final boundary = _receiptKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      
      if (boundary == null) {
        throw Exception('Failed to capture receipt');
      }

      // Capture as image
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      if (byteData == null) {
        throw Exception('Failed to convert image to bytes');
      }

      final pngBytes = byteData.buffer.asUint8List();

      // Save to temp directory
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/zealchat_receipt_${widget.transactionId}.png');
      await file.writeAsBytes(pngBytes);

      appLogger.i('Receipt image saved: ${file.path}');

      // Share the file
      final xFile = XFile(file.path);
      await Share.shareXFiles(
        [xFile],
        text: 'ZealChat Transaction Receipt',
      );

      appLogger.i('Receipt shared successfully');
    } catch (e) {
      appLogger.e('Error sharing receipt: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share receipt: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  Future<void> _forwardReceipt() async {
    setState(() {
      _isSharing = true;
    });

    try {
      // Capture receipt as image first
      await Future.delayed(const Duration(milliseconds: 100));

      final boundary = _receiptKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      
      if (boundary == null) {
        throw Exception('Failed to capture receipt');
      }

      // Capture as image
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      if (byteData == null) {
        throw Exception('Failed to convert image to bytes');
      }

      final pngBytes = byteData.buffer.asUint8List();

      // Save to temp directory
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/zealchat_receipt_${widget.transactionId}.png');
      await file.writeAsBytes(pngBytes);

      appLogger.i('Receipt image saved for forwarding: ${file.path}');

      // Share using the share_plus package (will show share sheet)
      final xFile = XFile(file.path);
      await Share.shareXFiles(
        [xFile],
        text: 'ZealChat Transaction Receipt',
        subject: 'Transaction Receipt',
      );

      appLogger.i('Receipt forwarded successfully');
    } catch (e) {
      appLogger.e('Error forwarding receipt: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to forward receipt: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }
}

// EXACT SAME RECEIPT ROW WIDGET AS AIRTIME BILL RECEIPT
class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
