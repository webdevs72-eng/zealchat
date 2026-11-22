import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/navigation_helper.dart';

class ErrorLoggingSettingsScreen extends ConsumerStatefulWidget {
  const ErrorLoggingSettingsScreen({super.key});

  @override
  ConsumerState<ErrorLoggingSettingsScreen> createState() =>
      _ErrorLoggingSettingsScreenState();
}

class _ErrorLoggingSettingsScreenState
    extends ConsumerState<ErrorLoggingSettingsScreen> {
  bool _isLoading = true;
  bool _tempErrorLoggingEnabled = false;
  int _totalUnresolvedErrors = 0;
  Map<String, int> _errorsBySeverity = {
    'critical': 0,
    'high': 0,
    'medium': 0,
    'low': 0,
  };
  Map<String, int> _errorsByType = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      setState(() => _isLoading = true);

      // Load error logging setting
      final settingsDoc = await FirebaseFirestore.instance
          .collection('admin_settings')
          .doc('temp_error_logging')
          .get();

      bool enabled = false;
      if (settingsDoc.exists) {
        enabled = settingsDoc.data()?['enabled'] ?? false;
      }

      // Load error statistics
      final statsResult = await FirebaseFunctions.instance
          .httpsCallable('getTempErrorStats')
          .call();

      if (statsResult.data != null && statsResult.data['success'] == true) {
        final stats = statsResult.data['stats'] as Map<dynamic, dynamic>;
        _totalUnresolvedErrors = stats['total_unresolved'] ?? 0;
        _errorsBySeverity = Map<String, int>.from(
          stats['by_severity'] ?? {'critical': 0, 'high': 0, 'medium': 0, 'low': 0},
        );
        _errorsByType = Map<String, int>.from(stats['by_type'] ?? {});
      }

      setState(() {
        _tempErrorLoggingEnabled = enabled;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load settings: $e')),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _toggleErrorLogging(bool value) async {
    try {
      setState(() => _isLoading = true);

      await FirebaseFirestore.instance
          .collection('admin_settings')
          .doc('temp_error_logging')
          .set({
        'enabled': value,
        'updated_at': FieldValue.serverTimestamp(),
      });

      setState(() {
        _tempErrorLoggingEnabled = value;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value
                  ? 'Error logging enabled'
                  : 'Error logging disabled',
            ),
            backgroundColor: value ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update setting: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Error Logging Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Main Toggle
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Temporary Error Logging',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Capture errors to database instead of showing raw errors to users',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _tempErrorLoggingEnabled,
                                onChanged: _isLoading
                                    ? null
                                    : _toggleErrorLogging,
                                activeThumbColor: Colors.green,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _tempErrorLoggingEnabled
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _tempErrorLoggingEnabled
                                  ? '✓ Enabled - Errors will be logged to tempErrors collection'
                                  : '✗ Disabled - Raw errors will be shown to users',
                              style: TextStyle(
                                color: _tempErrorLoggingEnabled
                                    ? Colors.green[700]
                                    : Colors.red[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Error Statistics
                  if (_tempErrorLoggingEnabled) ...[
                    Text(
                      'Error Statistics',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    // Total Unresolved
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Unresolved Errors',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _totalUnresolvedErrors.toString(),
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(
                                    color: _totalUnresolvedErrors > 0
                                        ? Colors.red
                                        : Colors.green,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // By Severity
                    Text(
                      'Errors by Severity',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ..._buildSeverityCards(isDark),
                    const SizedBox(height: 16),
                    // By Type
                    if (_errorsByType.isNotEmpty) ...[
                      Text(
                        'Errors by Type',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ..._buildTypeCards(isDark),
                    ],
                    const SizedBox(height: 24),
                    // View Full Log Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context.push('/admin/temp-errors');
                        },
                        icon: const Icon(Icons.bug_report_rounded),
                        label: const Text('View Full Error Log'),
                        style: ElevatedButton.styleFrom(
                          padding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ] else ...[
                    Card(
                      color: Colors.orange.withValues(alpha: 0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.info_rounded,
                                  color: Colors.orange[700],
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Error Logging Disabled',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.orange[700],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Enable error logging to capture and monitor application errors',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.orange[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  // Information Section
                  Card(
                    color: Colors.blue.withValues(alpha: 0.05),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'About Error Logging',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          _buildInfoBullet(
                            'When enabled, all application errors are logged to the tempErrors collection',
                          ),
                          const SizedBox(height: 8),
                          _buildInfoBullet(
                            'Users see friendly error messages instead of raw technical errors',
                          ),
                          const SizedBox(height: 8),
                          _buildInfoBullet(
                            'Sensitive data (PINs, tokens, cards) is automatically redacted',
                          ),
                          const SizedBox(height: 8),
                          _buildInfoBullet(
                            'Admins can review, categorize, and resolve errors from the dashboard',
                          ),
                          const SizedBox(height: 8),
                          _buildInfoBullet(
                            'Resolved errors older than 30 days are automatically cleaned up',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildSeverityCards(bool isDark) {
    const severityColors = {
      'critical': Colors.red,
      'high': Colors.orange,
      'medium': Colors.amber,
      'low': Colors.blue,
    };

    return _errorsBySeverity.entries.map((entry) {
      final severity = entry.key;
      final count = entry.value;
      final color = severityColors[severity] ?? Colors.grey;

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${severity[0].toUpperCase()}${severity.substring(1)}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    count.toString(),
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildTypeCards(bool isDark) {
    return _errorsByType.entries.map((entry) {
      final type = entry.key;
      final count = entry.value;

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _formatErrorType(type),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    count.toString(),
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildInfoBullet(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_circle_rounded,
              size: 16, color: Colors.blue),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }

  String _formatErrorType(String type) {
    // Convert snake_case to Title Case
    return type
        .split('_')
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}
