// Transaction Reports Screen - Phase 4
// Generate and view analytics reports with date range filtering

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class TransactionReportsScreen extends ConsumerStatefulWidget {
  const TransactionReportsScreen({super.key});

  @override
  ConsumerState<TransactionReportsScreen> createState() =>
      _TransactionReportsScreenState();
}

class _TransactionReportsScreenState
    extends ConsumerState<TransactionReportsScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final hasPermission =
        ref.watch(hasPermissionProvider(AdminPermission.viewReports));
    
    logPermissionCheck('TransactionReportsScreen', AdminPermission.viewReports, hasPermission);
    
    final reportAsync = ref.watch(transactionReportProvider);

    if (!hasPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transaction Reports')),
        body: const Center(
          child: Text('You do not have permission to view reports'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _exportReport(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Date Range Selector
          _buildDateRangeSelector(),
          
          // Report Content
          Expanded(
            child: reportAsync.when(
              data: (report) => _buildReportContent(report),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _buildErrorView(error.toString()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeSelector() {
    final period = ref.watch(selectedReportPeriodProvider);

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report Period',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildPeriodChip('Today', ReportPeriod.today, period),
                  _buildPeriodChip('Yesterday', ReportPeriod.yesterday, period),
                  _buildPeriodChip('Last 7 Days', ReportPeriod.last7Days, period),
                  _buildPeriodChip('Last 30 Days', ReportPeriod.last30Days, period),
                  _buildPeriodChip('This Month', ReportPeriod.thisMonth, period),
                  _buildPeriodChip('Last Month', ReportPeriod.lastMonth, period),
                  _buildPeriodChip('Custom', ReportPeriod.custom, period),
                ],
              ),
            ),
            if (period == ReportPeriod.custom) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildDateButton(
                      'Start Date',
                      _startDate,
                      () => _selectDate(true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildDateButton(
                      'End Date',
                      _endDate,
                      () => _selectDate(false),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            // Category Filter
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All Categories')),
                const DropdownMenuItem(value: 'airtime', child: Text('Airtime')),
                const DropdownMenuItem(value: 'data', child: Text('Data Bundle')),
                const DropdownMenuItem(value: 'cable_tv', child: Text('Cable TV')),
                const DropdownMenuItem(
                    value: 'electricity', child: Text('Electricity')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
                _updateReportParameters();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodChip(String label, ReportPeriod value, ReportPeriod current) {
    final isSelected = value == current;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) {
            ref.read(selectedReportPeriodProvider.notifier).state = value;
            if (value != ReportPeriod.custom) {
              _updateReportParameters();
            }
          }
        },
      ),
    );
  }

  Widget _buildDateButton(String label, DateTime? date, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today),
      label: Text(
        date != null ? DateFormat('MMM dd, yyyy').format(date) : label,
      ),
    );
  }

  Future<void> _selectDate(bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });

      if (_startDate != null && _endDate != null) {
        _updateReportParameters();
      }
    }
  }

  void _updateReportParameters() {
    final period = ref.read(selectedReportPeriodProvider);
    
    if (period == ReportPeriod.custom) {
      if (_startDate != null && _endDate != null) {
        ref.read(reportParametersProvider.notifier).state = ReportParameters(
          startDate: _startDate!,
          endDate: _endDate!,
          category: _selectedCategory,
        );
      }
    } else {
      final dateRange = ref.read(dateRangeForPeriodProvider);
      ref.read(reportParametersProvider.notifier).state = ReportParameters(
        startDate: dateRange.startDate,
        endDate: dateRange.endDate,
        category: _selectedCategory,
      );
    }
  }

  Widget _buildReportContent(TransactionReport report) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          _buildSummaryCards(report),
          const SizedBox(height: 24),

          // Category Breakdown
          Text(
            'Category Breakdown',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildCategoryBreakdown(report),
          const SizedBox(height: 24),

          // Top Performers
          Text(
            'Top Metrics',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildTopMetrics(report),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(TransactionReport report) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Total Transactions',
                report.totalTransactions.toString(),
                Icons.receipt_long,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                'Success Rate',
                '${report.successRate.toStringAsFixed(1)}%',
                Icons.check_circle,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                'Total Revenue',
                '₦${NumberFormat('#,##0.00').format(report.totalRevenue)}',
                Icons.attach_money,
                Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                'Total Profit',
                '₦${NumberFormat('#,##0.00').format(report.totalProfit)}',
                Icons.trending_up,
                Colors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBreakdown(TransactionReport report) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: report.categoryBreakdown.entries.map((entry) {
            final data = entry.value as Map<String, dynamic>;
            return Column(
              children: [
                _buildCategoryRow(
                  entry.key,
                  data['count'] as int? ?? 0,
                  (data['amount'] as num?)?.toDouble() ?? 0.0,
                  (data['profit'] as num?)?.toDouble() ?? 0.0,
                ),
                if (entry != report.categoryBreakdown.entries.last)
                  const Divider(),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildCategoryRow(
    String category,
    int count,
    double revenue,
    double profit,
  ) {
    IconData icon;
    Color color;

    switch (category.toLowerCase()) {
      case 'airtime':
        icon = Icons.phone_android;
        color = Colors.blue;
        break;
      case 'data':
        icon = Icons.wifi;
        color = Colors.green;
        break;
      case 'cable_tv':
        icon = Icons.tv;
        color = Colors.purple;
        break;
      case 'electricity':
        icon = Icons.bolt;
        color = Colors.orange;
        break;
      default:
        icon = Icons.receipt;
        color = Colors.grey;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              category.toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(count.toString()),
                Text(
                  'txns',
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₦${NumberFormat('#,##0').format(revenue)}'),
                Text(
                  'revenue',
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₦${NumberFormat('#,##0').format(profit)}'),
                Text(
                  'profit',
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMetrics(TransactionReport report) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildMetricRow(
              'Average Transaction',
              '₦${NumberFormat('#,##0.00').format(report.averageTransactionValue)}',
            ),
            const Divider(),
            _buildMetricRow(
              'Successful Transactions',
              report.successfulTransactions.toString(),
            ),
            const Divider(),
            _buildMetricRow(
              'Failed Transactions',
              report.failedTransactions.toString(),
            ),
            const Divider(),
            _buildMetricRow(
              'Profit Margin',
              '${((report.totalProfit / report.totalRevenue) * 100).toStringAsFixed(2)}%',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _exportReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export feature coming soon'),
      ),
    );
  }

  Widget _buildErrorView(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Failed to load report',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(error),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(transactionReportProvider);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
