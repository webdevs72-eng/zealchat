import 'package:freezed_annotation/freezed_annotation.dart';

part 'carousel_ad.freezed.dart';
part 'carousel_ad.g.dart';

/// Carousel Advertisement Model
/// Used for managing promotional banners in the app
@freezed
class CarouselAd with _$CarouselAd {
  const factory CarouselAd({
    required String id,
    required String imageUrl,
    required String title,
    String? description,
    String? promoText,
    String? actionUrl,
    String? actionType, // 'url', 'screen', 'product', 'bill'
    @Default(true) bool isActive,
    @Default(0) int displayOrder,
    @Default(0) int impressionCount,
    @Default(0) int clickCount,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _CarouselAd;

  factory CarouselAd.fromJson(Map<String, dynamic> json) =>
      _$CarouselAdFromJson(json);
}
