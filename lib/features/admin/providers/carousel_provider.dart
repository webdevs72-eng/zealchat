import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/carousel_ad.dart';

/// Carousel Ads Notifier Provider
/// Manages carousel advertisements with CRUD operations
class CarouselAdsNotifier extends StateNotifier<AsyncValue<List<CarouselAd>>> {
  CarouselAdsNotifier() : super(const AsyncValue.loading()) {
    _loadAds();
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _loadAds() async {
    try {
      state = const AsyncValue.loading();
      
      final snapshot = await _firestore
          .collection('carousel_ads')
          .orderBy('displayOrder')
          .get();

      final ads = snapshot.docs.map((doc) {
        final data = doc.data();
        return CarouselAd.fromJson({
          'id': doc.id,
          ...data,
          'createdAt': (data['createdAt'] as Timestamp?)?.toDate().toIso8601String(),
          'updatedAt': (data['updatedAt'] as Timestamp?)?.toDate().toIso8601String(),
          'startDate': (data['startDate'] as Timestamp?)?.toDate().toIso8601String(),
          'endDate': (data['endDate'] as Timestamp?)?.toDate().toIso8601String(),
        });
      }).toList();

      state = AsyncValue.data(ads);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Add new carousel ad (renamed from createAd)
  Future<void> addAd(CarouselAd ad) async {
    try {
      await _firestore.collection('carousel_ads').add({
        'imageUrl': ad.imageUrl,
        'title': ad.title,
        'description': ad.description,
        'actionUrl': ad.actionUrl,
        'actionType': ad.actionType,
        'isActive': ad.isActive,
        'displayOrder': ad.displayOrder,
        'startDate': ad.startDate,
        'endDate': ad.endDate,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadAds();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Update existing carousel ad
  Future<void> updateAd(CarouselAd ad) async {
    try {
      await _firestore.collection('carousel_ads').doc(ad.id).update({
        'imageUrl': ad.imageUrl,
        'title': ad.title,
        'description': ad.description,
        'actionUrl': ad.actionUrl,
        'actionType': ad.actionType,
        'isActive': ad.isActive,
        'displayOrder': ad.displayOrder,
        'startDate': ad.startDate,
        'endDate': ad.endDate,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _loadAds();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Delete carousel ad
  Future<void> deleteAd(String adId) async {
    try {
      await _firestore.collection('carousel_ads').doc(adId).delete();
      await _loadAds();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Toggle ad active status (alias for toggleAdStatus)
  Future<void> toggleActive(String adId, bool isActive) async {
    try {
      await _firestore.collection('carousel_ads').doc(adId).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _loadAds();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Alias for compatibility
  Future<void> toggleAdStatus(String adId, bool isActive) => toggleActive(adId, isActive);

  /// Alias for compatibility
  Future<void> createAd(CarouselAd ad) => addAd(ad);

  /// Reorder ads
  Future<void> reorderAds(List<CarouselAd> reorderedAds) async {
    try {
      final batch = _firestore.batch();
      
      for (var i = 0; i < reorderedAds.length; i++) {
        final ad = reorderedAds[i];
        batch.update(
          _firestore.collection('carousel_ads').doc(ad.id),
          {
            'displayOrder': i,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }

      await batch.commit();
      await _loadAds();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Refresh ads list
  Future<void> refresh() async {
    await _loadAds();
  }
}

/// Provider for carousel ads management
final carouselAdsNotifierProvider =
    StateNotifierProvider<CarouselAdsNotifier, AsyncValue<List<CarouselAd>>>(
  (ref) => CarouselAdsNotifier(),
);

/// Provider for active carousel ads (for display on home screen)
final activeCarouselAdsProvider = Provider<AsyncValue<List<CarouselAd>>>((ref) {
  final allAds = ref.watch(carouselAdsNotifierProvider);
  
  return allAds.whenData((ads) {
    final now = DateTime.now();
    return ads.where((ad) {
      if (!ad.isActive) return false;
      if (ad.startDate != null && now.isBefore(ad.startDate!)) return false;
      if (ad.endDate != null && now.isAfter(ad.endDate!)) return false;
      return true;
    }).toList();
  });
});
