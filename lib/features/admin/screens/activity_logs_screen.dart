// Activity Logs Screen - Phase 4
// View audit trail of admin activities with filtering

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class ActivityLogsScreen extends ConsumerStatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  ConsumerState<ActivityLogsScreen> createState() =>
      _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends ConsumerState<ActivityLogsScreen> {
  String? _selectedAction;
  String? _selectedAdminId;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(activityLogsProvider);
    final hasPermission =
        ref.watch(hasPermissionProvider(AdminPermission.viewActivityLogs));

    logPermissionCheck('ActivityLogsScreen', AdminPermission.viewActivityLogs, hasPermission);

    if (!hasPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('Activity Logs')),
        body: const Center(
          child: Text('You do not have permission to view activity logs'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(activityLogsProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search logs...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),

          // Active Filters
          if (_selectedAction != null || _selectedAdminId != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                children: [
                  if (_selectedAction != null)
                    Chip(
                      label: Text('Action: $_selectedAction'),
                      onDeleted: () {
                        setState(() {
                          _selectedAction = null;
                        });
                      },
                    ),
                  if (_selectedAdminId != null)
                    Chip(
                      label: Text('Admin: $_selectedAdminId'),
                      onDeleted: () {
                        setState(() {
                          _selectedAdminId = null;
                        });
                      },
                    ),
                ],
              ),
            ),

          // Logs List
          Expanded(
            child: logsAsync.when(
              data: (logs) {
                final filteredLogs = _filterLogs(logs);

                if (filteredLogs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 64, color: Colors.grey[600]),
                        const SizedBox(height: 16),
                        Text(
                          'No activity logs found',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your filters',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(activityLogsProvider);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredLogs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _buildLogCard(filteredLogs[index]);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text('Error: $error'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        ref.invalidate(activityLogsProvider);
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<AdminActivityLog> _filterLogs(List<AdminActivityLog> logs) {
    var filtered = logs;

    // Action filter
    if (_selectedAction != null) {
      filtered = filtered
          .where((log) =>
              log.action.toLowerCase().contains(_selectedAction!.toLowerCase()))
          .toList();
    }

    // Admin ID filter
    if (_selectedAdminId != null) {
      filtered = filtered
          .where((log) => log.adminId == _selectedAdminId)
          .toList();
    }

    // Search filter
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((log) {
        return log.action.toLowerCase().contains(query) ||
            log.details.toLowerCase().contains(query) ||
            log.adminName.toLowerCase().contains(query);
      }).toList();
    }

    return filtered;
  }

  Widget _buildLogCard(AdminActivityLog log) {
    IconData icon;
    Color iconColor;

    // Determine icon based on action
    if (log.action.contains('create') || log.action.contains('add')) {
      icon = Icons.add_circle;
      iconColor = Colors.green;
    } else if (log.action.contains('update') || log.action.contains('edit')) {
      icon = Icons.edit;
      iconColor = Colors.blue;
    } else if (log.action.contains('delete') || log.action.contains('remove')) {
      icon = Icons.delete;
      iconColor = Colors.red;
    } else if (log.action.contains('view') || log.action.contains('read')) {
      icon = Icons.visibility;
      iconColor = Colors.grey;
    } else if (log.action.contains('login') || log.action.contains('auth')) {
      icon = Icons.login;
      iconColor = Colors.purple;
    } else {
      icon = Icons.info;
      iconColor = Colors.orange;
    }

    return Card(
      child: InkWell(
        onTap: () => _showLogDetails(log),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: iconColor.withOpacity(0.2),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.action,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      log.details,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.person, size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          log.adminName,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.access_time,
                            size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          _formatDateTime(log.timestamp),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    if (log.ipAddress != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on,
                              size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            log.ipAddress!,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Logs'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Action Type',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedAction == null,
                    onSelected: (selected) {
                      setState(() {
                        _selectedAction = null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Create'),
                    selected: _selectedAction == 'create',
                    onSelected: (selected) {
                      setState(() {
                        _selectedAction = selected ? 'create' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Update'),
                    selected: _selectedAction == 'update',
                    onSelected: (selected) {
                      setState(() {
                        _selectedAction = selected ? 'update' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Delete'),
                    selected: _selectedAction == 'delete',
                    onSelected: (selected) {
                      setState(() {
                        _selectedAction = selected ? 'delete' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('View'),
                    selected: _selectedAction == 'view',
                    onSelected: (selected) {
                      setState(() {
                        _selectedAction = selected ? 'view' : null;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedAction = null;
                _selectedAdminId = null;
              });
              Navigator.pop(context);
            },
            child: const Text('Clear All'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _showLogDetails(AdminActivityLog log) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Activity Details',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),
              _buildDetailRow('Log ID', log.id),
              _buildDetailRow('Action', log.action),
              _buildDetailRow('Details', log.details),
              _buildDetailRow('Admin', log.adminName),
              _buildDetailRow('Admin ID', log.adminId),
              _buildDetailRow(
                'Timestamp',
                DateFormat('MMM dd, yyyy HH:mm:ss').format(log.timestamp),
              ),
              if (log.ipAddress != null)
                _buildDetailRow('IP Address', log.ipAddress!),
              if (log.metadata.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Additional Metadata',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                ...log.metadata.entries.map((entry) {
                  return _buildDetailRow(entry.key, entry.value.toString());
                }).toList(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 15),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM dd, yyyy').format(dateTime);
    }
  }
}
