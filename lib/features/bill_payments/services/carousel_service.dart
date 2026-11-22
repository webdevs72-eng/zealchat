import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/carousel_ad.dart';

/// Service for managing carousel ads
class CarouselService {
  final FirebaseFirestore _firestore;

  CarouselService({required this._firestore});

  /// Fetch all active carousel ads ordered by display_order
  Future<List<CarouselAd>> fetchActiveAds() async {
    try {
      final snapshot = await _firestore
          .collection('carousel_ads')
          .where('is_active', isEqualTo: true)
          .orderBy('display_order')
          .get();

      return snapshot.docs
          .map((doc) => CarouselAd.fromJson(doc.data()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch all carousel ads (for admin)
  Future<List<CarouselAd>> fetchAllAds() async {
    try {
      final snapshot = await _firestore
          .collection('carousel_ads')
          .orderBy('display_order')
          .get();

      return snapshot.docs
          .map((doc) => CarouselAd.fromJson(doc.data()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Create a new carousel ad (admin only)
  Future<CarouselAd> createAd({
    required String title,
    required String imageUrl,
    String? promoText,
    String? targetUrl,
    int displayOrder = 0,
  }) async {
    final docRef = await _firestore
        .collection('carousel_ads')
        .add({
          'title': title,
          'image_url': imageUrl,
          'promo_text': promoText,
          'target_url': targetUrl,
          'display_order': displayOrder,
          'is_active': true,
        });

    final doc = await docRef.get();
    return CarouselAd.fromJson(doc.data() as Map<String, dynamic>);
  }

  /// Update carousel ad (admin only)
  Future<CarouselAd> updateAd(
    String id, {
    String? title,
    String? imageUrl,
    String? promoText,
    String? targetUrl,
    bool? isActive,
    int? displayOrder,
  }) async {
    final updates = <String, dynamic>{};
    if (title != null) updates['title'] = title;
    if (imageUrl != null) updates['image_url'] = imageUrl;
    if (promoText != null) updates['promo_text'] = promoText;
    if (targetUrl != null) updates['target_url'] = targetUrl;
    if (isActive != null) updates['is_active'] = isActive;
    if (displayOrder != null) updates['display_order'] = displayOrder;

    await _firestore
        .collection('carousel_ads')
        .doc(id)
        .update(updates);

    final doc = await _firestore
        .collection('carousel_ads')
        .doc(id)
        .get();

    return CarouselAd.fromJson(doc.data() as Map<String, dynamic>);
  }

  /// Delete carousel ad (admin only)
  Future<void> deleteAd(String id) async {
    await _firestore
        .collection('carousel_ads')
        .doc(id)
        .delete();
  }

  /// Toggle ad active status (admin only)
  Future<CarouselAd> toggleAdStatus(String id) async {
    // First fetch current status
    final doc = await _firestore
        .collection('carousel_ads')
        .doc(id)
        .get();

    final data = doc.data() as Map<String, dynamic>;
    final isActive = data['is_active'] as bool? ?? true;

    await _firestore
        .collection('carousel_ads')
        .doc(id)
        .update({'is_active': !isActive});

    final updated = await _firestore
        .collection('carousel_ads')
        .doc(id)
        .get();

    return CarouselAd.fromJson(updated.data() as Map<String, dynamic>);
  }

  /// Record ad click (for analytics)
  Future<void> recordClick(String adId, [String? userId]) async {
    try {
      // Update click count
      await _firestore
          .collection('carousel_ads')
          .doc(adId)
          .update({
            'click_count': FieldValue.increment(1),
          });

      // Record in analytics (optional)
      if (userId != null) {
        await _firestore.collection('carousel_analytics').add({
          'ad_id': adId,
          'user_id': userId,
          'event_type': 'click',
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Silent fail for analytics
    }
  }

  /// Record ad impression
  Future<void> recordImpression(String adId, [String? userId]) async {
    try {
      // Update impression count
      await _firestore
          .collection('carousel_ads')
          .doc(adId)
          .update({
            'impression_count': FieldValue.increment(1),
          });

      // Record in analytics (optional)
      if (userId != null) {
        await _firestore.collection('carousel_analytics').add({
          'ad_id': adId,
          'user_id': userId,
          'event_type': 'impression',
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Silent fail for analytics
    }
  }
}
