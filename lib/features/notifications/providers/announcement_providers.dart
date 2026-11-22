import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SystemAnnouncement {
  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String priority;
  final String targetAudience;
  final DateTime? startAt;
  final DateTime? endAt;
  final DateTime createdAt;

  SystemAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    required this.priority,
    required this.targetAudience,
    this.startAt,
    this.endAt,
    required this.createdAt,
  });

  factory SystemAnnouncement.fromJson(Map<String, dynamic> json) {
    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.parse(value);
      return null;
    }

    return SystemAnnouncement(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      imageUrl: json['image_url'] as String?,
      priority: json['priority'] as String? ?? 'normal',
      targetAudience: json['target_audience'] as String? ?? 'all',
      startAt: parseDateTime(json['start_at']),
      endAt: parseDateTime(json['end_at']),
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }
}

final activeAnnouncementsProvider =
    FutureProvider<List<SystemAnnouncement>>((ref) async {
  final firestore = FirebaseFirestore.instance;
  final now = DateTime.now();

  try {
    // Show only the most recent announcement (limit 1)
    final snapshot = await firestore
        .collection('system_announcements')
        .where('is_active', isEqualTo: true)
        .orderBy('created_at', descending: true)
        .limit(1)
        .get();

    final announcements = snapshot.docs
        .map((doc) => SystemAnnouncement.fromJson({...doc.data(), 'id': doc.id}))
        .where((a) {
          final startOk = a.startAt == null || a.startAt!.isBefore(now);
          final endOk = a.endAt == null || a.endAt!.isAfter(now);
          return startOk && endOk;
        })
        .toList();

    // Sort by priority (high > normal > low), then by created date
    announcements.sort((a, b) {
      // Priority sorting: high=3, normal=2, low=1
      final priorityA = a.priority == 'high' ? 3 : (a.priority == 'low' ? 1 : 2);
      final priorityB = b.priority == 'high' ? 3 : (b.priority == 'low' ? 1 : 2);
      
      if (priorityA != priorityB) {
        return priorityB.compareTo(priorityA); // Higher priority first
      }
      
      // If same priority, sort by created_at (newest first)
      return b.createdAt.compareTo(a.createdAt);
    });

    return announcements;
  } catch (e) {
    return [];
  }
});
