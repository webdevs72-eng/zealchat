import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/carousel_ad.dart';
import '../services/carousel_service.dart';

final carouselServiceProvider = Provider<CarouselService>((ref) {
  return CarouselService(firestore: FirebaseFirestore.instance);
});

/// Fetch active carousel ads for display
final activeCarouselAdsProvider = FutureProvider<List<CarouselAd>>((ref) async {
  final service = ref.watch(carouselServiceProvider);
  return service.fetchActiveAds();
});

/// Fetch all carousel ads for admin (includes inactive)
final allCarouselAdsProvider = FutureProvider<List<CarouselAd>>((ref) async {
  final service = ref.watch(carouselServiceProvider);
  return service.fetchAllAds();
});

/// Notifier for managing carousel ads (admin operations)
class CarouselAdsNotifier extends AsyncNotifier<List<CarouselAd>> {
  late CarouselService _service;

  @override
  Future<List<CarouselAd>> build() async {
    _service = ref.watch(carouselServiceProvider);
    return _service.fetchAllAds();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _service.fetchAllAds());
  }

  Future<CarouselAd> createAd({
    required String title,
    required String imageUrl,
    String? promoText,
    String? targetUrl,
    int displayOrder = 0,
  }) async {
    final ad = await _service.createAd(
      title: title,
      imageUrl: imageUrl,
      promoText: promoText,
      targetUrl: targetUrl,
      displayOrder: displayOrder,
    );
    await refresh();
    return ad;
  }

  Future<CarouselAd> updateAd(
    String id, {
    String? title,
    String? imageUrl,
    String? promoText,
    String? targetUrl,
    bool? isActive,
    int? displayOrder,
  }) async {
    final ad = await _service.updateAd(
      id,
      title: title,
      imageUrl: imageUrl,
      promoText: promoText,
      targetUrl: targetUrl,
      isActive: isActive,
      displayOrder: displayOrder,
    );
    await refresh();
    return ad;
  }

  Future<void> deleteAd(String id) async {
    await _service.deleteAd(id);
    await refresh();
  }

  Future<void> toggleAdStatus(String id) async {
    await _service.toggleAdStatus(id);
    await refresh();
  }
}

final carouselAdsNotifierProvider =
    AsyncNotifierProvider<CarouselAdsNotifier, List<CarouselAd>>(
        CarouselAdsNotifier.new);
