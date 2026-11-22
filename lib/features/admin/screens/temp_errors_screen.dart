import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/navigation_helper.dart';

class TempErrorsScreen extends ConsumerStatefulWidget {
  const TempErrorsScreen({super.key});

  @override
  ConsumerState<TempErrorsScreen> createState() => _TempErrorsScreenState();
}

class _TempErrorsScreenState extends ConsumerState<TempErrorsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _errors = [];
  String? _selectedFilter;
  String? _selectedSeverity;

  @override
  void initState() {
    super.initState();
    _loadErrors();
  }

  Future<void> _loadErrors() async {
    try {
      setState(() => _isLoading = true);

      final result = await FirebaseFunctions.instance
          .httpsCallable('getTempErrors')
          .call({
        'limit': 100,
        'error_type': _selectedFilter,
        'severity': _selectedSeverity,
        'only_unresolved': true,
      }).timeout(const Duration(seconds: 30));

      if (result.data == null) {
        throw Exception('Empty response from server');
      }

      final data = result.data as Map<dynamic, dynamic>;
      
      if (data['success'] != true) {
        throw Exception(data['error'] ?? 'Failed to load errors');
      }
      
      final errorsList = data['errors'];
      if (errorsList is! List) {
        throw Exception('Invalid errors format from server');
      }

      // Convert the list items to proper Map<String, dynamic>
      final convertedErrors = <Map<String, dynamic>>[];
      for (final item in errorsList) {
        if (item is Map) {
          convertedErrors.add(Map<String, dynamic>.from(item));
        }
      }

      if (mounted) {
        setState(() {
          _errors = convertedErrors;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('[TEMP ERRORS] Error loading: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load errors: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resolveError(String errorId, String notes) async {
    try {
      await FirebaseFunctions.instance
          .httpsCallable('resolveTempError')
          .call({
        'error_id': errorId,
        'notes': notes,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error marked as resolved'),
            backgroundColor: Colors.green,
          ),
        );
      }

      _loadErrors();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to resolve error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Temporary Error Log'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _isLoading ? null : _loadErrors,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filters
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String?>(
                    value: _selectedFilter,
                    hint: const Text('Filter by type'),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('All Types'),
                      ),
                      ...['network', 'auth', 'validation', 'payment', 'api', 'database']
                          .map((type) => DropdownMenuItem(
                                value: type,
                                child: Text(
                                  type[0].toUpperCase() +
                                      type.substring(1),
                                ),
                              )),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedFilter = value);
                      _loadErrors();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<String?>(
                    value: _selectedSeverity,
                    hint: const Text('Filter by severity'),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('All Severities'),
                      ),
                      ...['critical', 'high', 'medium', 'low']
                          .map((severity) => DropdownMenuItem(
                                value: severity,
                                child: Text(
                                  severity[0].toUpperCase() +
                                      severity.substring(1),
                                ),
                              )),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedSeverity = value);
                      _loadErrors();
                    },
                  ),
                ),
              ],
            ),
          ),
          // Error List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errors.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 64,
                              color: Colors.green[400],
                            ),
                            const SizedBox(height: 16),
                            const Text('No errors found'),
                            const SizedBox(height: 8),
                            const Text('All caught errors have been resolved'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _errors.length,
                        itemBuilder: (context, index) {
                          final error = _errors[index];
                          return _ErrorTile(
                            error: error,
                            onResolve: _resolveError,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _ErrorTile extends StatelessWidget {
  final Map<String, dynamic> error;
  final Function(String, String) onResolve;

  const _ErrorTile({
    required this.error,
    required this.onResolve,
  });

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final severity = error['severity'] as String? ?? 'low';
    final errorType = error['error_type'] as String? ?? 'unknown';
    final message = error['user_message'] as String? ?? 'Unknown error';
    final timestamp = error['created_at'];
    final userId = error['user_id'] as String?;
    final operation = error['context']?['operation'] as String? ?? 'Unknown';

    String formattedTime = 'Unknown';
    if (timestamp != null) {
      try {
        final date = timestamp.toDate();
        formattedTime = DateFormat('MMM dd, yyyy HH:mm').format(date);
      } catch (_) {}
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ExpansionTile(
        leading: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: _getSeverityColor(severity),
            shape: BoxShape.circle,
          ),
        ),
        title: Text(message),
        subtitle: Text(
          '$errorType • $operation • $formattedTime',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Error ID', error['error_id'] ?? 'N/A'),
                const SizedBox(height: 8),
                _buildDetailRow('Severity', severity),
                const SizedBox(height: 8),
                _buildDetailRow('Type', errorType),
                const SizedBox(height: 8),
                _buildDetailRow('Function', error['context']?['function_name'] ?? 'N/A'),
                const SizedBox(height: 8),
                _buildDetailRow('Operation', operation),
                if (userId != null) ...[
                  const SizedBox(height: 8),
                  _buildDetailRow('User ID', userId),
                ],
                const SizedBox(height: 8),
                Text(
                  'Technical Error:',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    error['error_message'] ?? 'No details',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'Courier',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _showResolveDialog(context),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Resolve'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  void _showResolveDialog(BuildContext context) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark Error as Resolved'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add resolution notes (optional):'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'e.g., Fixed in API, User notified, etc.',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              onResolve(error['error_id'], controller.text);
              Navigator.pop(context);
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }
}
