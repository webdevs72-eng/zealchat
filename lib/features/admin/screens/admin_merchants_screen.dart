import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class AdminMerchantsScreen extends ConsumerStatefulWidget {
  const AdminMerchantsScreen({super.key});

  @override
  ConsumerState<AdminMerchantsScreen> createState() =>
      _AdminMerchantsScreenState();
}

class _AdminMerchantsScreenState extends ConsumerState<AdminMerchantsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchant Management'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _MerchantList(statusFilter: 'pending'),
          _MerchantList(statusFilter: 'approved'),
          _MerchantList(statusFilter: 'rejected'),
          _MerchantList(statusFilter: null),
        ],
      ),
    );
  }
}

class _MerchantList extends ConsumerWidget {
  final String? statusFilter;
  const _MerchantList({required this.statusFilter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchantsAsync = ref.watch(adminMerchantsProvider(statusFilter));

    return merchantsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (merchants) {
        if (merchants.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 64,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 16),
                Text('No merchants', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: merchants.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) =>
              _MerchantCard(merchant: merchants[index]),
        );
      },
    );
  }
}

class _MerchantCard extends ConsumerStatefulWidget {
  final AdminMerchant merchant;
  const _MerchantCard({required this.merchant});

  @override
  ConsumerState<_MerchantCard> createState() => _MerchantCardState();
}

class _MerchantCardState extends ConsumerState<_MerchantCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.merchant;
    final statusColor = _getStatusColor(m.approvalStatus);
    final dateFormat = DateFormat('MMM d, yyyy');

    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.indigo[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: m.logo_url != null
                  ? Image.network(
                      m.logo_url!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.store, size: 24),
                    )
                  : const Icon(Icons.store, size: 24),
            ),
            title: Text(
              m.businessName,
              style: const TextStyle(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              m.contactEmail.isNotEmpty ? m.contactEmail : 'No email',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                m.approvalStatus.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
          ),
          if (_isExpanded) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Business Name', m.businessName),
                  _buildInfoRow(
                    'Email',
                    m.contactEmail.isNotEmpty ? m.contactEmail : 'No email',
                  ),
                  if (m.contactPhone != null)
                    _buildInfoRow('Phone', m.contactPhone!),
                  if (m.businessAddress != null)
                    _buildInfoRow('Address', m.businessAddress!),
                  _buildInfoRow(
                    'Rating',
                    '⭐ ${(m.rating ?? 0.0).toStringAsFixed(1)}/5.0',
                  ),
                  _buildInfoRow('Products', (m.totalProducts ?? 0).toString()),
                  _buildInfoRow('Orders', (m.totalOrders ?? 0).toString()),
                  _buildInfoRow('Verified', m.verified ? 'Yes' : 'No'),
                  _buildInfoRow('Suspended', m.isSuspended ? 'Yes' : 'No'),
                  _buildInfoRow('Created', dateFormat.format(m.createdAt)),
                  if (m.description != null) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(m.description!, style: const TextStyle(fontSize: 13)),
                  ],
                  if (m.businessRegistration != null &&
                      m.businessRegistration!.isNotEmpty)
                    _buildInfoRow('CAC Reg. No.', m.businessRegistration!),
                  if (m.taxId != null && m.taxId!.isNotEmpty)
                    _buildInfoRow('Tax ID (NIN/TIN)', m.taxId!),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      context.push('/admin/merchants/${m.id}');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo[700],
                    ),
                    child: const Text(
                      'View Details & Actions',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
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
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
