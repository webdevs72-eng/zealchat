import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import 'dart:convert';

/// Admin dashboard to review unrecognized API and webhook responses
/// This allows the system to learn and grow from every mistake
class UnsupportedResponsesScreen extends ConsumerStatefulWidget {
  const UnsupportedResponsesScreen({super.key});

  @override
  ConsumerState<UnsupportedResponsesScreen> createState() => _UnsupportedResponsesScreenState();
}

class _UnsupportedResponsesScreenState extends ConsumerState<UnsupportedResponsesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _filter = 'all'; // all, unreviewed, reviewed

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: const Text('System Learning Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'API Responses', icon: Icon(Icons.api)),
            Tab(text: 'Webhooks', icon: Icon(Icons.webhook)),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() => _filter = value);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All')),
              const PopupMenuItem(value: 'unreviewed', child: Text('Unreviewed Only')),
              const PopupMenuItem(value: 'reviewed', child: Text('Reviewed')),
            ],
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAPIResponsesList(isDark),
          _buildWebhookResponsesList(isDark),
        ],
      ),
    );
  }

  Widget _buildAPIResponsesList(bool isDark) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('unsupported_api_responses')
        .orderBy('created_at', descending: true);

    if (_filter == 'unreviewed') {
      query = query.where('reviewed', isEqualTo: false);
    } else if (_filter == 'reviewed') {
      query = query.where('reviewed', isEqualTo: true);
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _buildEmptyState(
            isDark,
            'No API Response Logs',
            _filter == 'unreviewed' 
                ? 'All unrecognized API responses have been reviewed!' 
                : 'Unrecognized API responses will appear here for review.',
            Icons.check_circle_outline,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            return _buildAPIResponseCard(isDark, doc.id, data);
          },
        );
      },
    );
  }

  Widget _buildWebhookResponsesList(bool isDark) {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('unsupported_webhook_responses')
        .orderBy('created_at', descending: true);

    if (_filter == 'unreviewed') {
      query = query.where('reviewed', isEqualTo: false);
    } else if (_filter == 'reviewed') {
      query = query.where('reviewed', isEqualTo: true);
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _buildEmptyState(
            isDark,
            'No Webhook Logs',
            _filter == 'unreviewed'
                ? 'All unrecognized webhooks have been reviewed!'
                : 'Unrecognized webhooks will appear here for review.',
            Icons.check_circle_outline,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            return _buildWebhookCard(isDark, doc.id, data);
          },
        );
      },
    );
  }

  Widget _buildEmptyState(bool isDark, String title, String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.green),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAPIResponseCard(bool isDark, String docId, Map<String, dynamic> data) {
    final dateFormat = DateFormat('MMM dd, yyyy • hh:mm a');
    final createdAt = (data['created_at'] as Timestamp?)?.toDate();
    final reviewed = data['reviewed'] as bool? ?? false;
    final resolved = data['resolved'] as bool? ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: isDark ? AppColors.cardDark : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: reviewed 
              ? Colors.green.withOpacity(0.3) 
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: InkWell(
        onTap: () => _showAPIResponseDetail(docId, data),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: reviewed ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      reviewed ? (resolved ? 'RESOLVED' : 'REVIEWED') : 'NEEDS REVIEW',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: reviewed ? Colors.green[700] : Colors.orange[700],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.api,
                    size: 16,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${data['bill_category'] ?? 'Unknown'} - ${data['provider'] ?? 'Unknown Provider'}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Reason: ${data['reason'] ?? 'Unknown'}',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    createdAt != null ? dateFormat.format(createdAt) : 'Unknown date',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '₦${NumberFormat('#,##0.00').format(data['amount'] ?? 0)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              if (data['admin_notes'] != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '📝 ${data['admin_notes']}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWebhookCard(bool isDark, String docId, Map<String, dynamic> data) {
    final dateFormat = DateFormat('MMM dd, yyyy • hh:mm a');
    final createdAt = (data['created_at'] as Timestamp?)?.toDate();
    final reviewed = data['reviewed'] as bool? ?? false;
    final resolved = data['resolved'] as bool? ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: isDark ? AppColors.cardDark : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: reviewed 
              ? Colors.green.withOpacity(0.3) 
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: InkWell(
        onTap: () => _showWebhookDetail(docId, data),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: reviewed ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      reviewed ? (resolved ? 'RESOLVED' : 'REVIEWED') : 'NEEDS REVIEW',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: reviewed ? Colors.green[700] : Colors.orange[700],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.webhook,
                    size: 16,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${data['webhook_type'] ?? 'Unknown'} - ${data['event_type'] ?? 'Unknown Event'}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Reason: ${data['reason'] ?? 'Unknown'}',
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    createdAt != null ? dateFormat.format(createdAt) : 'Unknown date',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
              if (data['admin_notes'] != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '📝 ${data['admin_notes']}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showAPIResponseDetail(String docId, Map<String, dynamic> data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(
                      'API Response Details',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildDetailSection('Transaction Info', [
                      _buildDetailRow('Transaction ID', data['transaction_id']),
                      _buildDetailRow('User ID', data['user_id']),
                      _buildDetailRow('Category', data['bill_category']),
                      _buildDetailRow('Provider', data['provider']),
                      _buildDetailRow('Amount', '₦${NumberFormat('#,##0.00').format(data['amount'] ?? 0)}'),
                      _buildDetailRow('Reason', data['reason']),
                    ]),
                    const SizedBox(height: 16),
                    _buildDetailSection('API Details', [
                      _buildDetailRow('Endpoint', data['api_endpoint']),
                      _buildDetailRow('HTTP Status', data['http_status']?.toString() ?? 'N/A'),
                      if (data['error_message'] != null)
                        _buildDetailRow('Error Message', data['error_message']),
                    ]),
                    const SizedBox(height: 16),
                    _buildJSONSection('Request Payload', data['request_payload']),
                    const SizedBox(height: 16),
                    _buildJSONSection('Response Payload', data['response_payload']),
                    const SizedBox(height: 16),
                    _buildAdminActions(docId, 'unsupported_api_responses', data),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWebhookDetail(String docId, Map<String, dynamic> data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(
                      'Webhook Details',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildDetailSection('Webhook Info', [
                      _buildDetailRow('Webhook Type', data['webhook_type']),
                      _buildDetailRow('Event Type', data['event_type']),
                      _buildDetailRow('Reason', data['reason']),
                      if (data['transaction_id'] != null)
                        _buildDetailRow('Transaction ID', data['transaction_id']),
                      if (data['payscribe_transaction_id'] != null)
                        _buildDetailRow('Payscribe Trans ID', data['payscribe_transaction_id']),
                      if (data['our_reference'] != null)
                        _buildDetailRow('Our Reference', data['our_reference']),
                    ]),
                    const SizedBox(height: 16),
                    _buildJSONSection('Payload', data['payload']),
                    const SizedBox(height: 16),
                    if (data['headers'] != null)
                      _buildJSONSection('Headers', data['headers']),
                    const SizedBox(height: 16),
                    _buildAdminActions(docId, 'unsupported_webhook_responses', data),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value?.toString() ?? 'N/A',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJSONSection(String title, dynamic data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final jsonString = const JsonEncoder.withIndent('  ').convert(data ?? {});
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.copy, size: 20),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: jsonString));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copied to clipboard')),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
            ),
          ),
          child: SelectableText(
            jsonString,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: isDark ? Colors.green[300] : Colors.green[900],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAdminActions(String docId, String collection, Map<String, dynamic> data) {
    final reviewed = data['reviewed'] as bool? ?? false;
    final resolved = data['resolved'] as bool? ?? false;
    final adminNotes = data['admin_notes'] as String?;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Admin Actions',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).brightness == Brightness.dark 
                ? AppColors.textPrimaryDark 
                : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (!reviewed)
          ElevatedButton.icon(
            onPressed: () => _markAsReviewed(docId, collection),
            icon: const Icon(Icons.check),
            label: const Text('Mark as Reviewed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        if (reviewed && !resolved)
          ElevatedButton.icon(
            onPressed: () => _markAsResolved(docId, collection),
            icon: const Icon(Icons.check_circle),
            label: const Text('Mark as Resolved'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            labelText: 'Admin Notes',
            hintText: 'Add notes about this issue and how it was fixed...',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.save),
              onPressed: () {
                // Save notes
              },
            ),
          ),
          maxLines: 3,
          controller: TextEditingController(text: adminNotes),
        ),
      ],
    );
  }

  Future<void> _markAsReviewed(String docId, String collection) async {
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .update({
        'reviewed': true,
        'reviewed_at': FieldValue.serverTimestamp(),
      });
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Marked as reviewed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _markAsResolved(String docId, String collection) async {
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .update({
        'resolved': true,
        'resolved_at': FieldValue.serverTimestamp(),
      });
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Marked as resolved'),
            backgroundColor: Colors.blue,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
