import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';
import '../../../core/constants/app_theme.dart';

class AdminMerchantDetailScreen extends ConsumerStatefulWidget {
  final String merchantId;

  const AdminMerchantDetailScreen({super.key, required this.merchantId});

  @override
  ConsumerState<AdminMerchantDetailScreen> createState() =>
      _AdminMerchantDetailScreenState();
}

class _AdminMerchantDetailScreenState
    extends ConsumerState<AdminMerchantDetailScreen> {
  late TextEditingController _rejectionReasonController;
  late TextEditingController _notesController;
  bool _isProcessing = false;
  AdminMerchant? _merchant;

  @override
  void initState() {
    super.initState();
    _rejectionReasonController = TextEditingController();
    _notesController = TextEditingController();
    _fetchMerchant();
  }

  Future<void> _fetchMerchant() async {
    try {
      final merchant = await ref.read(
        adminMerchantProvider(widget.merchantId).future,
      );
      if (mounted) {
        setState(() => _merchant = merchant);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading merchant: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _rejectionReasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _approveMerchant() async {
    if (_merchant == null) return;
    setState(() => _isProcessing = true);
    try {
      final notes = _notesController.text.trim();
      await ref.read(approveMerchantProvider(_merchant!.id).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Merchant approved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) context.go('/admin/merchants');
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _rejectMerchant() async {
    if (_merchant == null) return;
    if (_rejectionReasonController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please provide a rejection reason'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final reason = _rejectionReasonController.text.trim();
      await ref.read(
        rejectMerchantProvider({
          'merchantId': _merchant!.id,
          'reason': reason,
        }).future,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Merchant rejected'),
            backgroundColor: Colors.green,
          ),
        );
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) context.go('/admin/merchants');
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _suspendMerchant() async {
    if (_merchant == null) return;
    if (_rejectionReasonController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please provide a suspension reason'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final reason = _rejectionReasonController.text.trim();
      await ref.read(
        suspendMerchantProvider({
          'merchantId': _merchant!.id,
          'reason': reason,
        }).future,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Merchant suspended'),
            backgroundColor: Colors.green,
          ),
        );
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) context.go('/admin/merchants');
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while fetching
    if (_merchant == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Merchant Details'),
          backgroundColor: Colors.indigo[900],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final merchant = _merchant!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchant Details'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Merchant Header Card
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.indigo[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: merchant.logo_url != null
                              ? Image.network(
                                  merchant.logo_url!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.store, size: 40),
                                )
                              : const Icon(Icons.store, size: 40),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                merchant.businessName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                merchant.merchantProfileName ?? 'Unknown',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getStatusColor(
                                    merchant.approvalStatus,
                                  ).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  merchant.approvalStatus.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _getStatusColor(
                                      merchant.approvalStatus,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      'Email',
                      merchant.contactEmail.isNotEmpty
                          ? merchant.contactEmail
                          : 'N/A',
                    ),
                    _buildInfoRow('Phone', merchant.contactPhone ?? 'N/A'),
                    _buildInfoRow('Address', merchant.businessAddress ?? 'N/A'),
                    _buildInfoRow(
                      'Rating',
                      '⭐ ${(merchant.rating ?? 0.0).toStringAsFixed(1)} / 5.0',
                    ),
                    _buildInfoRow('Products', '${merchant.totalProducts ?? 0}'),
                    _buildInfoRow(
                      'Total Orders',
                      '${merchant.totalOrders ?? 0}',
                    ),
                    if (merchant.businessRegistration != null &&
                        merchant.businessRegistration!.isNotEmpty)
                      _buildInfoRow(
                        'CAC Reg. No.',
                        merchant.businessRegistration!,
                      ),
                    if (merchant.taxId != null && merchant.taxId!.isNotEmpty)
                      _buildInfoRow('Tax ID (NIN/TIN)', merchant.taxId!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Business Details Section
            if (merchant.description != null) ...[
              const Text(
                'Business Description',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(merchant.description!),
              ),
              const SizedBox(height: 24),
            ],

            // Verification Status
            if (merchant.approvalStatus == 'pending') ...[
              const Text(
                'Verification Status',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.orange),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildVerificationItem(
                      'Business Registration (CAC)',
                      merchant.businessRegistration != null &&
                              merchant.businessRegistration!.isNotEmpty
                          ? merchant.businessRegistration!
                          : 'Not provided',
                    ),
                    _buildVerificationItem(
                      'Tax ID (NIN/TIN)',
                      merchant.taxId != null && merchant.taxId!.isNotEmpty
                          ? merchant.taxId!
                          : 'Not provided',
                    ),
                    _buildVerificationItem(
                      'Verification Status',
                      merchant.verified ? 'Verified' : 'Pending',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Action Buttons - Only show if pending
            if (merchant.approvalStatus == 'pending') ...[
              const Text(
                'Administrative Actions',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLines: 2,
                enabled: !_isProcessing,
                decoration: const InputDecoration(
                  labelText: 'Approval Notes (optional)',
                  hintText: 'Add any approval notes or KYC details...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _approveMerchant,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          '✅ Approve Merchant',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _rejectionReasonController,
                maxLines: 2,
                enabled: !_isProcessing,
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason',
                  hintText: 'Provide reason for rejection or suspension...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _rejectMerchant,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        '❌ Reject',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isProcessing ? null : _suspendMerchant,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        '⚠️ Suspend',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            // Already approved - show unsuspend option if suspended
            if (merchant.approvalStatus == 'approved' &&
                merchant.isSuspended) ...[
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  try {
                    await ref.read(
                      unsuspendMerchantProvider(merchant.id).future,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ Merchant unsuspended')),
                      );
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (mounted) context.go('/admin/merchants');
                      });
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text('🔓 Unsuspend Merchant'),
              ),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationItem(String label, String status) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: status == 'Provided' || status == 'Verified'
                  ? Colors.green[100]
                  : Colors.grey[200],
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 12,
                color: status == 'Provided' || status == 'Verified'
                    ? Colors.green[900]
                    : Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
