/// Transfer Receipt Screen
/// 
/// Displays successful transfer receipt with share functionality

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../providers/transfer_provider.dart';

class TransferReceiptScreen extends StatelessWidget {
  const TransferReceiptScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final transferProvider = context.watch<TransferProvider>();
    final result = transferProvider.lastTransferResult;

    if (result == null) {
      // No transfer result, redirect back
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/wallet');
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        _exitToWallet(context);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transfer Receipt'),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _exitToWallet(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Share Receipt',
              onPressed: () => _shareReceipt(context, result),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Success Icon
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 50,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Success Message
              const Text(
                'Transfer Successful',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your money is on its way',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 32),

              // Receipt Card
              Card(
                elevation: 0,
                color: isDark ? Colors.grey[850] : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Amount
                      Center(
                        child: Column(
                          children: [
                            Text(
                              'Amount Sent',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '₦${result.amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Transaction Details
                      Text(
                        'Transaction Details',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),

                      _ReceiptRow(
                        label: 'Recipient',
                        value: result.recipient.accountName,
                      ),
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Account Number',
                        value: result.recipient.accountNumber,
                      ),
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Bank',
                        value: result.recipient.bankName,
                      ),
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Reference',
                        value: result.reference,
                        copyable: true,
                      ),
                      if (result.transId != null) ...[
                        const SizedBox(height: 12),
                        _ReceiptRow(
                          label: 'Transaction ID',
                          value: result.transId!,
                          copyable: true,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Date & Time',
                        value: DateFormat('MMM dd, yyyy • hh:mm a').format(result.timestamp),
                      ),
                      const SizedBox(height: 12),
                      _ReceiptRow(
                        label: 'Status',
                        value: 'Completed',
                        valueColor: Colors.green,
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Fee Breakdown
                      Text(
                        'Fee Breakdown',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),

                      _ReceiptRow(
                        label: 'Transfer Amount',
                        value: '₦${result.amount.toStringAsFixed(2)}',
                      ),
                      const SizedBox(height: 8),
                      _ReceiptRow(
                        label: 'Transaction Fee',
                        value: '₦${result.payscribeFee.toStringAsFixed(2)}',
                        isSubtext: true,
                      ),
                      if (result.adminFee > 0) ...[
                        const SizedBox(height: 8),
                        _ReceiptRow(
                          label: 'Service Fee',
                          value: '₦${result.adminFee.toStringAsFixed(2)}',
                          isSubtext: true,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Debited',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              '₦${result.totalDeduction.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),

                      // New Balance
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.blue.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.account_balance_wallet,
                                  color: Colors.blue[700],
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'New Balance',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue[700],
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '₦${result.newBalance.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.blue[700],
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

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _shareReceipt(context, result),
                      icon: const Icon(Icons.share),
                      label: const Text('Share'),
                      style: OutlinedButton.styleFrom(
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
                      onPressed: () => _exitToWallet(context),
                      icon: const Icon(Icons.home),
                      label: const Text('Done'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Make Another Transfer Button
              TextButton(
                onPressed: () {
                  transferProvider.clearForm();
                  transferProvider.clearTransferResult();
                  context.go('/transfer');
                },
                child: const Text('Make Another Transfer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _exitToWallet(BuildContext context) {
    final transferProvider = context.read<TransferProvider>();
    transferProvider.clearForm();
    transferProvider.clearTransferResult();
    context.go('/wallet');
  }

  void _shareReceipt(BuildContext context, dynamic result) {
    final receiptText = '''
🧾 TRANSFER RECEIPT

✅ Status: Completed

💰 Amount Sent: ₦${result.amount.toStringAsFixed(2)}

📋 RECIPIENT DETAILS
Name: ${result.recipient.accountName}
Account: ${result.recipient.accountNumber}
Bank: ${result.recipient.bankName}

📝 TRANSACTION INFO
Reference: ${result.reference}
${result.transId != null ? 'Transaction ID: ${result.transId}\n' : ''}Date: ${DateFormat('MMM dd, yyyy • hh:mm a').format(result.timestamp)}

💵 FEE BREAKDOWN
Transfer Amount: ₦${result.amount.toStringAsFixed(2)}
Transaction Fee: ₦${result.payscribeFee.toStringAsFixed(2)}
${result.adminFee > 0 ? 'Service Fee: ₦${result.adminFee.toStringAsFixed(2)}\n' : ''}Total Debited: ₦${result.totalDeduction.toStringAsFixed(2)}

💼 New Balance: ₦${result.newBalance.toStringAsFixed(2)}

---
Powered by ZealChat
''';

    Share.share(
      receiptText,
      subject: 'Transfer Receipt',
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool copyable;
  final bool isSubtext;
  final Color? valueColor;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.copyable = false,
    this.isSubtext = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isSubtext ? 13 : 14,
            color: isSubtext ? Colors.grey[600] : Colors.grey[700],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: isSubtext ? 13 : 14,
                    fontWeight: isSubtext ? FontWeight.normal : FontWeight.w600,
                    color: valueColor ?? (isSubtext ? Colors.grey[600] : null),
                  ),
                ),
              ),
              if (copyable) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      Icons.copy,
                      size: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
