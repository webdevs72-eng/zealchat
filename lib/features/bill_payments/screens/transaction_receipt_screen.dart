import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;
import 'dart:io';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/navigation_helper.dart';

class TransactionReceiptScreen extends ConsumerStatefulWidget {
  final String transactionId;

  const TransactionReceiptScreen({
    super.key,
    required this.transactionId,
  });

  @override
  ConsumerState<TransactionReceiptScreen> createState() => _TransactionReceiptScreenState();
}

class _TransactionReceiptScreenState extends ConsumerState<TransactionReceiptScreen> {
  bool _isSharing = false;
  final GlobalKey _receiptKey = GlobalKey();
  String? _previousStatus;

  @override
  void initState() {
    super.initState();
    appLogger.i('Transaction receipt screen initialized: ${widget.transactionId}');
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _getTransactionStream() {
    return FirebaseFirestore.instance
        .collection('bill_payment_transactions')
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
          onPressed: () => context.go('/bills'),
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
          final currentStatus = transaction['status'] as String?;

          // Detect status change and show notification
          if (_previousStatus != null &&
              _previousStatus != currentStatus &&
              currentStatus != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _showStatusChangeNotification(
                context,
                _previousStatus!,
                currentStatus,
                isDark,
              );
            });
          }
          _previousStatus = currentStatus;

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

  void _showStatusChangeNotification(
    BuildContext context,
    String oldStatus,
    String newStatus,
    bool isDark,
  ) {
    final isSuccess = newStatus.toLowerCase() == 'completed';
    final isFailed = newStatus.toLowerCase() == 'failed';

    if (!isSuccess && !isFailed) return; // Only notify on terminal states

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isSuccess
                    ? 'Transaction completed successfully!'
                    : 'Transaction failed',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );

    appLogger.i('Transaction status changed: $oldStatus → $newStatus');
  }

  Widget _buildReceipt(bool isDark, Map<String, dynamic> transaction) {
    final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦');
    final dateFormat = DateFormat('MMM dd, yyyy • hh:mm a');
    
    // Parse transaction data
    final status = transaction['status'] as String;
    final category = transaction['category'] as String;
    final provider = transaction['provider'] as String;
    final recipient = transaction['recipient'] as String;
    final amount = (transaction['amount'] as num).toDouble();
    final totalCharged = (transaction['total_charged'] as num?)?.toDouble() ?? amount;
    final metadata = transaction['metadata'] as Map<String, dynamic>? ?? {};
    final createdAt = (transaction['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
    final completedAt = (transaction['completed_at'] as Timestamp?)?.toDate();
    final payscribeRef = transaction['payscribe_reference'] as String?;
    final zealPointsUsed = metadata['zealpoints_used'] as num? ?? 0;
    final zealPointDiscount = metadata['zealpoint_discount'] as num? ?? 0;

    // Determine status type
    final statusLower = status.toLowerCase();
    final isSuccess = statusLower == 'completed';
    final isPending = statusLower == 'pending' || statusLower == 'processing';
    
    // Get category-specific title
    String categoryTitle = _getCategoryTitle(category);
    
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
                  // ZealChat Branding Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.accent],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'ZealChat',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

              // Status Header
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
                      categoryTitle,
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
                          'We\'re confirming delivery with our provider.\nYou\'ll be notified once complete.',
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

              // Transaction Details Card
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
                      if (payscribeRef != null)
                        _ReceiptRow('Payscribe Reference', payscribeRef),
                      
                      // Category-specific details
                      ..._buildCategorySpecificRows(category, provider, recipient, metadata, currencyFormat, transaction),
                      
                      _ReceiptRow('Amount', currencyFormat.format(amount)),
                      if (zealPointsUsed > 0) ...[
                        _ReceiptRow('ZealPoints Used', zealPointsUsed.toString()),
                        _ReceiptRow('ZealPoint Discount', currencyFormat.format(zealPointDiscount)),
                      ],
                      _ReceiptRow('Total Charged', currencyFormat.format(totalCharged)),
                      _ReceiptRow('Status', status.toUpperCase()),
                      _ReceiptRow('Date', dateFormat.format(createdAt)),
                      if (completedAt != null)
                        _ReceiptRow('Completed', dateFormat.format(completedAt)),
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

          // Action Buttons (NOT included in screenshot)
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
                  onPressed: () => context.go('/bills'),
                  icon: const Icon(Icons.receipt_long_rounded),
                  label: const Text('New Transaction'),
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

          // Support Info (NOT included in screenshot)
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

  String _getCategoryTitle(String category) {
    switch (category.toLowerCase()) {
      case 'airtime':
        return 'Airtime Top-Up';
      case 'data':
        return 'Data Purchase';
      case 'electricity':
        return 'Electricity Bill Payment';
      case 'cable':
      case 'cabletv':
      case 'cable_tv':
        return 'Cable TV Subscription';
      case 'water':
        return 'Water Bill Payment';
      case 'betting':
        return 'Betting Wallet Funding';
      case 'recharge_card':
      case 'rechargecard':
      case 'recharge_pins':
        return 'Recharge Card Printing';
      case 'airtime_to_cash':
      case 'airtimetocash':
        return 'Airtime to Cash Conversion';
      default:
        // Dynamic fallback - capitalizes category name
        final words = category.split('_');
        return words.map((word) => 
          word.isEmpty ? '' : '${word[0].toUpperCase()}${word.substring(1)}'
        ).join(' ') + ' Transaction';
    }
  }

  List<Widget> _buildCategorySpecificRows(
    String category,
    String provider,
    String recipient,
    Map<String, dynamic> metadata,
    NumberFormat currencyFormat,
    Map<String, dynamic> transaction,
  ) {
    final rows = <Widget>[];

    switch (category.toLowerCase()) {
      case 'airtime':
        rows.addAll([
          _ReceiptRow('Phone Number', recipient),
          _ReceiptRow('Network', provider.toUpperCase()),
        ]);
        break;

      case 'data':
        rows.addAll([
          _ReceiptRow('Phone Number', recipient),
          _ReceiptRow('Network', provider.toUpperCase()),
          if (metadata['plan_name'] != null)
            _ReceiptRow('Data Plan', metadata['plan_name'] as String),
          if (metadata['plan_id'] != null)
            _ReceiptRow('Plan Code', metadata['plan_id'] as String),
        ]);
        break;

      case 'electricity':
        rows.addAll([
          _ReceiptRow('Meter Number', recipient),
          _ReceiptRow('Disco', provider.toUpperCase()),
          if (metadata['meter_type'] != null)
            _ReceiptRow('Meter Type', (metadata['meter_type'] as String).toUpperCase()),
          if (metadata['customer_name'] != null)
            _ReceiptRow('Customer Name', metadata['customer_name'] as String),
          if (metadata['address'] != null)
            _ReceiptRow('Address', metadata['address'] as String),
          if (metadata['token'] != null)
            _ReceiptRow('Token', metadata['token'] as String),
        ]);
        break;

      case 'cable':
      case 'cabletv':
      case 'cable_tv':
        rows.addAll([
          _ReceiptRow('Smart Card / IUC', recipient),
          _ReceiptRow('Provider', provider.toUpperCase()),
          if (metadata['customer_name'] != null)
            _ReceiptRow('Customer Name', metadata['customer_name'] as String),
          if (metadata['plan_name'] != null)
            _ReceiptRow('Bouquet', metadata['plan_name'] as String),
          if (metadata['current_bouquet'] != null)
            _ReceiptRow('Previous Bouquet', metadata['current_bouquet'] as String),
        ]);
        break;

      case 'water':
        rows.addAll([
          _ReceiptRow('Account Number', recipient),
          _ReceiptRow('Provider', provider.toUpperCase()),
          if (metadata['customer_name'] != null)
            _ReceiptRow('Customer Name', metadata['customer_name'] as String),
        ]);
        break;

      case 'betting':
        rows.addAll([
          _ReceiptRow('Customer ID', recipient),
          _ReceiptRow('Betting Provider', provider.toUpperCase()),
          if (metadata['customer_name'] != null)
            _ReceiptRow('Account Name', metadata['customer_name'] as String),
        ]);
        break;

      case 'recharge_card':
      case 'rechargecard':
      case 'recharge_pins':
        rows.addAll([
          _ReceiptRow('Network', provider.toUpperCase()),
          if (metadata['quantity'] != null)
            _ReceiptRow('Quantity', metadata['quantity'].toString()),
          if (metadata['pin_amount'] != null)
            _ReceiptRow('Per PIN Amount', currencyFormat.format(metadata['pin_amount'])),
          if (metadata['pins'] != null) ...[
            const SizedBox(height: 8),
            _buildPINsSection(metadata['pins'] as List),
          ],
        ]);
        
        // Add PDF download button if available
        final pdfUrl = transaction['pdf_url'] as String?;
        if (pdfUrl != null && pdfUrl.isNotEmpty) {
          rows.add(const SizedBox(height: 12));
          rows.add(_buildPDFDownloadButton(pdfUrl));
        }
        break;

      case 'airtime_to_cash':
      case 'airtimetocash':
        rows.addAll([
          _ReceiptRow('Phone Number', recipient),
          _ReceiptRow('Network', provider.toUpperCase()),
          if (metadata['conversion_rate'] != null)
            _ReceiptRow('Conversion Rate', '${metadata['conversion_rate']}%'),
          if (metadata['transfer_number'] != null)
            _ReceiptRow('Transfer To', metadata['transfer_number'] as String),
          if (metadata['instructions'] != null) ...[
            const SizedBox(height: 8),
            _buildInstructionsSection(metadata['instructions'] as String),
          ],
        ]);
        break;

      default:
        // Dynamic fallback for unknown bill types
        // Shows provider, recipient, and any additional metadata fields
        rows.addAll([
          _ReceiptRow('Recipient', recipient),
          _ReceiptRow('Provider', provider.toUpperCase()),
        ]);
        
        // Add any additional metadata fields dynamically
        metadata.forEach((key, value) {
          if (value != null && 
              key != 'zealpoints_used' && 
              key != 'zealpoint_discount' &&
              key != 'awaiting_webhook_confirmation' &&
              key != 'requires_review' &&
              !key.startsWith('payscribe_')) {
            // Format key: convert snake_case to Title Case
            final formattedKey = key.split('_').map((word) => 
              word.isEmpty ? '' : '${word[0].toUpperCase()}${word.substring(1)}'
            ).join(' ');
            
            rows.add(_ReceiptRow(formattedKey, value.toString()));
          }
        });
    }

    return rows;
  }

  Widget _buildPDFDownloadButton(String pdfUrl) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: ElevatedButton.icon(
        onPressed: () async {
          try {
            final uri = Uri.parse(pdfUrl);
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            } else {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to open PDF'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          } catch (e) {
            appLogger.e('Error opening PDF: $e');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
        icon: const Icon(Icons.picture_as_pdf, size: 20),
        label: const Text('Download Branded Cards PDF'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildPINsSection(List pins) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recharge PINs',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          ...pins.take(10).map((pin) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${pin['serial']} - ${pin['pin']}',
                style: const TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
              ),
            );
          }),
          if (pins.length > 10)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '+ ${pins.length - 10} more PINs',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInstructionsSection(String instructions) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.warning.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              Text(
                'Instructions',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            instructions,
            style: const TextStyle(
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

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