import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'core/utils/logger.dart';
import 'features/admin/services/announcement_service.dart';

/// Test FCM Screen
/// 
/// This screen allows you to send test FCM notifications
/// directly from the app to verify the system works.
class TestFCMScreen extends StatefulWidget {
  const TestFCMScreen({super.key});

  @override
  State<TestFCMScreen> createState() => _TestFCMScreenState();
}

class _TestFCMScreenState extends State<TestFCMScreen> {
  bool _sending = false;
  String? _result;
  String? _notificationId;

  Future<void> _sendTestNotification() async {
    setState(() {
      _sending = true;
      _result = null;
      _notificationId = null;
    });

    try {
      appLogger.i('🚀 Sending test FCM notification...');

      final announcementService = AnnouncementService();
      
      // Create test announcement with FCM notification
      final announcementId = await announcementService.createAnnouncement(
        title: '🔔 Test FCM Notification',
        body: 'This is a test announcement sent at ${DateTime.now().toString().substring(11, 19)}. If you see this, FCM is working perfectly!',
        priority: 'high',
        targetAudience: 'all',
        isActive: true,
        sendNotification: true, // This triggers FCM
      );

      appLogger.i('✅ Test announcement created: $announcementId');

      // Wait a few seconds for Cloud Function to process
      await Future.delayed(const Duration(seconds: 5));

      // Check if FCM was sent
      final announcementDoc = await FirebaseFirestore.instance
          .collection('system_announcements')
          .doc(announcementId)
          .get();

      final notificationSent = announcementDoc.data()?['notification_sent'] ?? false;
      final fcmId = announcementDoc.data()?['fcm_notification_id'];

      if (notificationSent) {
        setState(() {
          _result = '✅ SUCCESS! FCM notification sent.\n\nCheck your device now!';
          _notificationId = fcmId;
        });
      } else {
        setState(() {
          _result = '⚠️  Announcement created but FCM status unknown.\n\nCheck Cloud Functions logs.';
          _notificationId = announcementId;
        });
      }

    } catch (e, stackTrace) {
      appLogger.e('Failed to send test FCM', error: e, stackTrace: stackTrace);
      setState(() {
        _result = '❌ ERROR: $e';
      });
    } finally {
      setState(() {
        _sending = false;
      });
    }
  }

  Future<void> _checkFCMStatus() async {
    if (_notificationId == null) return;

    try {
      setState(() {
        _result = '🔍 Checking FCM status...';
      });

      // Wait a moment for Cloud Function to process
      await Future.delayed(const Duration(seconds: 2));

      appLogger.i('Checking FCM status for announcement: $_notificationId');

      // Check system_announcements first
      final announcementDoc = await FirebaseFirestore.instance
          .collection('system_announcements')
          .doc(_notificationId)
          .get();

      if (!announcementDoc.exists) {
        setState(() {
          _result = '❌ Announcement not found in Firestore';
        });
        return;
      }

      final announcementData = announcementDoc.data()!;
      appLogger.i('Announcement data: $announcementData');

      // Check the fcm_topic_notifications collection
      appLogger.i('Querying fcm_topic_notifications...');
      
      final fcmQuerySnapshot = await FirebaseFirestore.instance
          .collection('fcm_topic_notifications')
          .orderBy('created_at', descending: true)
          .limit(10)
          .get();

      appLogger.i('Found ${fcmQuerySnapshot.docs.length} FCM notification documents');

      String statusMessage = '📊 FCM Status Check:\n\n';
      statusMessage += 'Announcement ID: $_notificationId\n';
      statusMessage += 'notification_sent: ${announcementData['notification_sent']}\n';
      statusMessage += 'fcm_notification_id: ${announcementData['fcm_notification_id']}\n\n';

      if (fcmQuerySnapshot.docs.isEmpty) {
        statusMessage += '❌ NO FCM requests found in fcm_topic_notifications\n\n';
        statusMessage += 'This means:\n';
        statusMessage += '• FCMNotificationSender.sendToTopic() may not have been called\n';
        statusMessage += '• Or write to Firestore failed\n';
        statusMessage += '• Check console logs for errors';
      } else {
        statusMessage += '✅ Found ${fcmQuerySnapshot.docs.length} FCM request(s)\n\n';
        statusMessage += 'Latest FCM requests:\n';
        
        for (var doc in fcmQuerySnapshot.docs.take(3)) {
          final data = doc.data();
          statusMessage += '\n• ID: ${doc.id.substring(0, 8)}...\n';
          statusMessage += '  Status: ${data['status']}\n';
          statusMessage += '  Topic: ${data['topic']}\n';
          statusMessage += '  Title: ${data['title']}\n';
          if (data['error'] != null) {
            statusMessage += '  Error: ${data['error']}\n';
          }
        }
      }

      setState(() {
        _result = statusMessage;
      });

    } catch (e, stackTrace) {
      appLogger.e('Error checking FCM status', error: e, stackTrace: stackTrace);
      setState(() {
        _result = '❌ Error checking status: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Test FCM System'),
        backgroundColor: isDark ? Colors.black : Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'FCM Test Information',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'This will send a real FCM push notification to all users subscribed to the "announcements" topic.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'What happens:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      '1. Creates announcement in Firestore\n'
                      '2. Triggers Cloud Function\n'
                      '3. Sends FCM to topic\n'
                      '4. Delivers to subscribed devices',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              color: Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.orange[700]),
                        const SizedBox(width: 8),
                        Text(
                          'Cloud Functions Permission Required',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange[900],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'If FCM is not working, the Cloud Functions service account '
                      'needs IAM permission to send FCM messages.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'See: FCM_PERMISSION_FIX.md for detailed instructions',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _sending ? null : _sendTestNotification,
              icon: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Icon(Icons.send),
              label: Text(_sending ? 'Sending...' : 'Send Test FCM Notification'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            if (_result != null) ...[
              const SizedBox(height: 24),
              Card(
                color: _result!.contains('SUCCESS')
                    ? Colors.green[50]
                    : _result!.contains('ERROR')
                        ? Colors.red[50]
                        : Colors.orange[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Result:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _result!.contains('SUCCESS')
                              ? Colors.green[900]
                              : _result!.contains('ERROR')
                                  ? Colors.red[900]
                                  : Colors.orange[900],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_result!),
                      if (_notificationId != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'ID: $_notificationId',
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _checkFCMStatus,
                          child: const Text('Check FCM Status'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const Spacer(),
            const Card(
              color: Color(0xFFFFF9C4),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Important Notes:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• You must be logged in\n'
                      '• User must be subscribed to topics\n'
                      '• Cloud Functions must be deployed\n'
                      '• Check device notifications',
                      style: TextStyle(fontSize: 12),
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
}
