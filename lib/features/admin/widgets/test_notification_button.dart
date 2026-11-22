import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/utils/logger.dart';

/// Debug widget to test admin notifications
/// Add this to admin dashboard for testing
class TestNotificationButton extends StatefulWidget {
  const TestNotificationButton({super.key});

  @override
  State<TestNotificationButton> createState() => _TestNotificationButtonState();
}

class _TestNotificationButtonState extends State<TestNotificationButton> {
  bool _testing = false;
  String? _result;

  Future<void> _runDiagnostics() async {
    setState(() {
      _testing = true;
      _result = '🔍 Running diagnostics...\n\n';
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _result = '❌ No user logged in';
        _testing = false;
      });
      return;
    }

    final results = <String>[];

    try {
      // 1. Check if user is admin
      results.add('1️⃣ Checking admin status...');
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      final isAdmin = userDoc.data()?['is_admin'] ?? false;
      results.add(isAdmin ? '✅ User is admin' : '❌ User is NOT admin');
      
      // 2. Check FCM token
      results.add('\n2️⃣ Checking FCM token...');
      final fcmService = FCMService();
      final token = fcmService.fcmToken;
      results.add(token != null && token.isNotEmpty
          ? '✅ FCM token exists: ${token.substring(0, 20)}...'
          : '❌ No FCM token found');
      
      // 3. Check notification settings
      results.add('\n3️⃣ Checking notification settings...');
      final settingsDoc = await FirebaseFirestore.instance
          .collection('admin_settings')
          .doc('notification_settings')
          .get();
      
      if (settingsDoc.exists) {
        final depositEnabled = settingsDoc.data()?['deposit_notifications_enabled'] ?? false;
        final failedEnabled = settingsDoc.data()?['failed_deposit_notifications_enabled'] ?? false;
        results.add('✅ Settings found:');
        results.add('   Deposit: ${depositEnabled ? "ON" : "OFF"}');
        results.add('   Failed: ${failedEnabled ? "ON" : "OFF"}');
      } else {
        results.add('❌ Notification settings not found');
      }
      
      // 4. Subscribe to admins topic
      results.add('\n4️⃣ Subscribing to admins topic...');
      await fcmService.subscribeToTopic('admins');
      results.add('✅ Subscribed to admins topic');
      
      // 5. Send test notification
      results.add('\n5️⃣ Sending test notification...');
      await FirebaseFirestore.instance
          .collection('fcm_topic_notifications')
          .add({
        'topic': 'admins',
        'title': '🧪 Test Admin Notification',
        'body': 'If you see this, notifications are working!',
        'data': {
          'type': 'test',
          'click_action': 'FLUTTER_NOTIFICATION_CLICK',
          'route': '/admin',
        },
        'created_at': FieldValue.serverTimestamp(),
      });
      results.add('✅ Test notification queued');
      results.add('   Check your notification tray in 5 seconds');
      
      setState(() {
        _result = results.join('\n');
        _testing = false;
      });
      
      appLogger.i('Diagnostics complete:\n${results.join('\n')}');
      
    } catch (e, st) {
      results.add('\n❌ Error: $e');
      setState(() {
        _result = results.join('\n');
        _testing = false;
      });
      appLogger.e('Diagnostics failed', error: e, stackTrace: st);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bug_report, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Notification Diagnostics',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _testing ? null : _runDiagnostics,
              icon: _testing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow),
              label: Text(_testing ? 'Testing...' : 'Run Diagnostics'),
            ),
            if (_result != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  _result!,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
