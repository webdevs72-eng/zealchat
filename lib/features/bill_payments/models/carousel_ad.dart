import 'package:json_annotation/json_annotation.dart';

part 'carousel_ad.g.dart';

@JsonSerializable()
class CarouselAd {
  final String id;
  final String title;
  final String imageUrl;
  final String? promoText;
  final String? targetUrl;
  final bool isActive;
  final int displayOrder;
  final int clickCount;
  final int impressionCount;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  const CarouselAd({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.promoText,
    this.targetUrl,
    required this.isActive,
    required this.displayOrder,
    this.clickCount = 0,
    this.impressionCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CarouselAd.fromJson(Map<String, dynamic> json) =>
      _$CarouselAdFromJson(json);

  Map<String, dynamic> toJson() => _$CarouselAdToJson(this);

  CarouselAd copyWith({
    String? id,
    String? title,
    String? imageUrl,
    String? promoText,
    String? targetUrl,
    bool? isActive,
    int? displayOrder,
    int? clickCount,
    int? impressionCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CarouselAd(
      id: id ?? this.id,
      title: title ?? this.title,
      imageUrl: imageUrl ?? this.imageUrl,
      promoText: promoText ?? this.promoText,
      targetUrl: targetUrl ?? this.targetUrl,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      clickCount: clickCount ?? this.clickCount,
      impressionCount: impressionCount ?? this.impressionCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
