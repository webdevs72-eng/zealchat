import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

/// Admin Response Review Screen
/// 
/// Manage responses that need manual review (no matching rule)
class AdminResponseReviewScreen extends StatefulWidget {
  const AdminResponseReviewScreen({Key? key}) : super(key: key);

  @override
  State<AdminResponseReviewScreen> createState() => _AdminResponseReviewScreenState();
}

class _AdminResponseReviewScreenState extends State<AdminResponseReviewScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedProvider = 'all';
  bool _showReviewed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Response Review Queue'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const AdminReviewQueueStatsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filters
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedProvider,
                    decoration: const InputDecoration(
                      labelText: 'Provider',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All Providers')),
                      DropdownMenuItem(value: 'vtung', child: Text('VTU.ng')),
                      DropdownMenuItem(value: 'payscribe', child: Text('Payscribe')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedProvider = value!;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                FilterChip(
                  label: const Text('Show Reviewed'),
                  selected: _showReviewed,
                  onSelected: (value) {
                    setState(() {
                      _showReviewed = value;
                    });
                  },
                ),
              ],
            ),
          ),

          // Review Queue List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _buildQuery(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text(
                          _showReviewed
                              ? 'No reviewed responses'
                              : 'No pending reviews',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    return _ReviewQueueCard(
                      doc: doc,
                      onReviewed: () {
                        // Refresh list
                        setState(() {});
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _buildQuery() {
    var query = _firestore.collection('responseReviewQueue').orderBy('createdAt', descending: true);

    // Filter by provider
    if (_selectedProvider != 'all') {
      query = query.where('providerId', isEqualTo: _selectedProvider) as Query<Map<String, dynamic>>;
    }

    // Filter by reviewed status
    query = query.where('reviewed', isEqualTo: _showReviewed) as Query<Map<String, dynamic>>;

    return query.limit(50).snapshots();
  }
}

class _ReviewQueueCard extends StatelessWidget {
  final DocumentSnapshot doc;
  final VoidCallback onReviewed;

  const _ReviewQueueCard({
    required this.doc,
    required this.onReviewed,
  });

  @override
  Widget build(BuildContext context) {
    final data = doc.data() as Map<String, dynamic>;
    final reviewed = data['reviewed'] ?? false;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ExpansionTile(
        leading: Icon(
          reviewed ? Icons.check_circle : Icons.pending,
          color: reviewed ? Colors.green : Colors.orange,
        ),
        title: Text(
          'Transaction: ${data['transactionId'] ?? 'Unknown'}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Provider: ${data['providerId']} | Bill: ${data['billType']}'),
            Text('Amount: ₦${data['amount']} | ${data['recipient']}'),
            Text(
              'Created: ${_formatDate(data['createdAt'])}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Raw Response
                _SectionHeader('Raw Response'),
                const SizedBox(height: 8),
                _JsonViewer(data: data['rawResponse']),
                const SizedBox(height: 16),

                // Extracted Candidates
                if (data['extractedCandidates'] != null) ...[
                  _SectionHeader('Suggested Fields'),
                  const SizedBox(height: 8),
                  _CandidateFields(candidates: data['extractedCandidates']),
                  const SizedBox(height: 16),
                ],

                // Review Section
                if (!reviewed) ...[
                  _SectionHeader('Review Actions'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.check),
                          label: const Text('Mark as Success'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          onPressed: () => _reviewEntry(
                            context,
                            doc.id,
                            'success',
                            data,
                            onReviewed,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.close),
                          label: const Text('Mark as Failed'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          onPressed: () => _reviewEntry(
                            context,
                            doc.id,
                            'failed',
                            data,
                            onReviewed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Create Response Rule'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => AdminCreateRuleScreen(
                            providerId: data['providerId'],
                            billType: data['billType'],
                            rawResponse: data['rawResponse'],
                            extractedCandidates: data['extractedCandidates'],
                          ),
                        ),
                      );
                    },
                  ),
                ] else ...[
                  _SectionHeader('Review Details'),
                  const SizedBox(height: 8),
                  Text('Resolved Status: ${data['resolvedStatus']}'),
                  Text('Reviewed By: ${data['reviewedBy']}'),
                  Text('Reviewed At: ${_formatDate(data['reviewedAt'])}'),
                  if (data['adminNotes'] != null) Text('Notes: ${data['adminNotes']}'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static void _reviewEntry(
    BuildContext context,
    String queueId,
    String resolvedStatus,
    Map<String, dynamic> data,
    VoidCallback onReviewed,
  ) async {
    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm ${resolvedStatus.toUpperCase()}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Mark this transaction as $resolvedStatus?'),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: 'Admin Notes (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Get current admin user ID (you'd need to implement this)
      final adminId = 'admin_user'; // TODO: Get from auth

      // Update review queue
      await FirebaseFirestore.instance
          .collection('responseReviewQueue')
          .doc(queueId)
          .update({
        'reviewed': true,
        'reviewedBy': adminId,
        'reviewedAt': FieldValue.serverTimestamp(),
        'resolvedStatus': resolvedStatus,
        'adminNotes': notesController.text.isEmpty ? null : notesController.text,
      });

      // Update the transaction
      await FirebaseFirestore.instance
          .collection('billTransactions')
          .doc(data['transactionId'])
          .update({
        'status': resolvedStatus,
        'needsReview': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Transaction marked as $resolvedStatus')),
      );

      onReviewed();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  static String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
    }
    return timestamp.toString();
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _JsonViewer extends StatelessWidget {
  final dynamic data;

  const _JsonViewer({required this.data});

  @override
  Widget build(BuildContext context) {
    final jsonString = const JsonEncoder.withIndent('  ').convert(data);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                jsonString,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
          ),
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
    );
  }
}

class _CandidateFields extends StatelessWidget {
  final Map<String, dynamic> candidates;

  const _CandidateFields({required this.candidates});

  @override
  Widget build(BuildContext context) {
    final statusFields = candidates['possibleStatusFields'] as List? ?? [];
    final messageFields = candidates['possibleMessageFields'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (statusFields.isNotEmpty) ...[
          const Text(
            'Possible Status Fields:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...statusFields.map((field) {
            final data = field as Map<String, dynamic>;
            return Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Text('• ${data['field']}: ${data['value']}'),
            );
          }).toList(),
        ],
        if (messageFields.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text(
            'Possible Message Fields:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...messageFields.map((field) {
            final data = field as Map<String, dynamic>;
            return Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Text('• ${data['field']}: ${data['value']}'),
            );
          }).toList(),
        ],
      ],
    );
  }
}

/// Create Response Rule Screen
class AdminCreateRuleScreen extends StatefulWidget {
  final String providerId;
  final String? billType;
  final Map<String, dynamic> rawResponse;
  final Map<String, dynamic>? extractedCandidates;

  const AdminCreateRuleScreen({
    Key? key,
    required this.providerId,
    this.billType,
    required this.rawResponse,
    this.extractedCandidates,
  }) : super(key: key);

  @override
  State<AdminCreateRuleScreen> createState() => _AdminCreateRuleScreenState();
}

class _AdminCreateRuleScreenState extends State<AdminCreateRuleScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _targetFieldController = TextEditingController();
  final _patternController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  String _matchType = 'contains';
  String _resolvedStatus = 'success';
  bool _caseSensitive = false;
  int _priority = 50;
  String? _selectedBillType;
  
  String? _testResult;
  bool _testPassed = false;

  @override
  void initState() {
    super.initState();
    _selectedBillType = widget.billType;
  }

  void _testRule() {
    if (!_formKey.currentState!.validate()) return;

    // Simple test logic (backend would use actual rule evaluator)
    final targetField = _targetFieldController.text;
    final pattern = _patternController.text;

    try {
      // Extract value from response
      final value = _extractValueByPath(widget.rawResponse, targetField);
      
      if (value == null) {
        setState(() {
          _testResult = '❌ Field "$targetField" not found in response';
          _testPassed = false;
        });
        return;
      }

      // Check match
      final valueStr = value.toString();
      bool matches = false;

      switch (_matchType) {
        case 'contains':
          matches = _caseSensitive
              ? valueStr.contains(pattern)
              : valueStr.toLowerCase().contains(pattern.toLowerCase());
          break;
        case 'equals':
          matches = _caseSensitive
              ? valueStr == pattern
              : valueStr.toLowerCase() == pattern.toLowerCase();
          break;
        case 'regex':
          final regex = RegExp(pattern, caseSensitive: _caseSensitive);
          matches = regex.hasMatch(valueStr);
          break;
      }

      setState(() {
        _testPassed = matches;
        _testResult = matches
            ? '✅ Match: $targetField="$value" $_matchType "$pattern"'
            : '❌ No match: $targetField="$value" does not $_matchType "$pattern"';
      });
    } catch (e) {
      setState(() {
        _testResult = '❌ Error: $e';
        _testPassed = false;
      });
    }
  }

  dynamic _extractValueByPath(Map<String, dynamic> obj, String path) {
    final keys = path.split('.');
    dynamic current = obj;

    for (final key in keys) {
      if (current is Map && current.containsKey(key)) {
        current = current[key];
      } else {
        return null;
      }
    }

    return current;
  }

  Future<void> _saveRule() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await FirebaseFirestore.instance.collection('responseRules').add({
        'providerId': widget.providerId,
        'billType': _selectedBillType,
        'targetField': _targetFieldController.text,
        'matchType': _matchType,
        'pattern': _patternController.text,
        'caseSensitive': _caseSensitive,
        'resolvedStatus': _resolvedStatus,
        'priority': _priority,
        'active': true,
        'description': _descriptionController.text,
        'createdBy': 'admin_user', // TODO: Get from auth
        'createdAt': FieldValue.serverTimestamp(),
        'matchCount': 0,
      });

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Response rule created successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Response Rule'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Provider: ${widget.providerId}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Bill Type
            DropdownButtonFormField<String?>(
              value: _selectedBillType,
              decoration: const InputDecoration(
                labelText: 'Bill Type (null = applies to all)',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('All Bill Types')),
                DropdownMenuItem(value: 'airtime', child: Text('Airtime')),
                DropdownMenuItem(value: 'data', child: Text('Data')),
                DropdownMenuItem(value: 'power', child: Text('Power')),
                DropdownMenuItem(value: 'tv', child: Text('TV')),
                DropdownMenuItem(value: 'recharge_pin', child: Text('Recharge Pin')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedBillType = value;
                });
              },
            ),
            const SizedBox(height: 16),

            // Target Field
            TextFormField(
              controller: _targetFieldController,
              decoration: const InputDecoration(
                labelText: 'Target Field (JSON path)',
                hintText: 'code or data.message',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Match Type
            DropdownButtonFormField<String>(
              value: _matchType,
              decoration: const InputDecoration(
                labelText: 'Match Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'contains', child: Text('Contains')),
                DropdownMenuItem(value: 'equals', child: Text('Equals')),
                DropdownMenuItem(value: 'regex', child: Text('Regex')),
              ],
              onChanged: (value) {
                setState(() {
                  _matchType = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            // Pattern
            TextFormField(
              controller: _patternController,
              decoration: const InputDecoration(
                labelText: 'Pattern',
                hintText: '000 or success',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Case Sensitive
            CheckboxListTile(
              title: const Text('Case Sensitive'),
              value: _caseSensitive,
              onChanged: (value) {
                setState(() {
                  _caseSensitive = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            // Resolved Status
            DropdownButtonFormField<String>(
              value: _resolvedStatus,
              decoration: const InputDecoration(
                labelText: 'Resolved Status',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'success', child: Text('Success')),
                DropdownMenuItem(value: 'failed', child: Text('Failed')),
                DropdownMenuItem(value: 'pending', child: Text('Pending')),
              ],
              onChanged: (value) {
                setState(() {
                  _resolvedStatus = value!;
                });
              },
            ),
            const SizedBox(height: 16),

            // Priority
            TextFormField(
              initialValue: _priority.toString(),
              decoration: const InputDecoration(
                labelText: 'Priority (higher = evaluated first)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) {
                _priority = int.tryParse(value) ?? 50;
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),

            // Test Button
            ElevatedButton.icon(
              icon: const Icon(Icons.science),
              label: const Text('Test Rule'),
              onPressed: _testRule,
            ),
            if (_testResult != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _testPassed ? Colors.green[50] : Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _testPassed ? Colors.green : Colors.red,
                  ),
                ),
                child: Text(_testResult!),
              ),
            ],
            const SizedBox(height: 24),

            // Save Button
            ElevatedButton(
              onPressed: _saveRule,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
              child: const Text('Save Rule'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Review Queue Stats Screen
class AdminReviewQueueStatsScreen extends StatelessWidget {
  const AdminReviewQueueStatsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Queue Statistics'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('responseReviewQueue')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          
          int totalPending = 0;
          int totalReviewed = 0;
          final Map<String, Map<String, int>> byProvider = {};

          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            final reviewed = data['reviewed'] ?? false;
            final provider = data['providerId'] ?? 'unknown';

            if (reviewed) {
              totalReviewed++;
            } else {
              totalPending++;
            }

            if (!byProvider.containsKey(provider)) {
              byProvider[provider] = {'pending': 0, 'reviewed': 0};
            }

            if (reviewed) {
              byProvider[provider]!['reviewed'] = byProvider[provider]!['reviewed']! + 1;
            } else {
              byProvider[provider]!['pending'] = byProvider[provider]!['pending']! + 1;
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StatCard(
                title: 'Total Pending',
                value: totalPending.toString(),
                icon: Icons.pending,
                color: Colors.orange,
              ),
              _StatCard(
                title: 'Total Reviewed',
                value: totalReviewed.toString(),
                icon: Icons.check_circle,
                color: Colors.green,
              ),
              const SizedBox(height: 24),
              const Text(
                'By Provider',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...byProvider.entries.map((entry) {
                final provider = entry.key;
                final stats = entry.value;
                return Card(
                  child: ListTile(
                    title: Text(provider.toUpperCase()),
                    subtitle: Text(
                      'Pending: ${stats['pending']} | Reviewed: ${stats['reviewed']}',
                    ),
                  ),
                );
              }).toList(),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(width: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
