import 'package:json_annotation/json_annotation.dart';

part 'review.g.dart';

@JsonSerializable()
class Review {
  final String id;
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'merchant_id')
  final String merchantId;
  @JsonKey(name: 'order_id')
  final String orderId;
  final int rating;
  final String? title;
  final String? comment;
  @JsonKey(name: 'is_verified_purchase')
  final bool isVerifiedPurchase;
  @JsonKey(name: 'helpful_count')
  final int helpfulCount;
  @JsonKey(name: 'unhelpful_count')
  final int unhelpfulCount;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  // Populated by service (not from JSON)
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? userName;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? userAvatar;

  const Review({
    required this.id,
    required this.userId,
    required this.merchantId,
    required this.orderId,
    required this.rating,
    this.title,
    this.comment,
    required this.isVerifiedPurchase,
    this.helpfulCount = 0,
    this.unhelpfulCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.userName,
    this.userAvatar,
  });

  factory Review.fromJson(Map<String, dynamic> json) => _$ReviewFromJson(json);

  Map<String, dynamic> toJson() => _$ReviewToJson(this);

  Review copyWith({
    String? id,
    String? userId,
    String? merchantId,
    String? orderId,
    int? rating,
    String? title,
    String? comment,
    bool? isVerifiedPurchase,
    int? helpfulCount,
    int? unhelpfulCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userName,
    String? userAvatar,
  }) {
    return Review(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      merchantId: merchantId ?? this.merchantId,
      orderId: orderId ?? this.orderId,
      rating: rating ?? this.rating,
      title: title ?? this.title,
      comment: comment ?? this.comment,
      isVerifiedPurchase: isVerifiedPurchase ?? this.isVerifiedPurchase,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      unhelpfulCount: unhelpfulCount ?? this.unhelpfulCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
    );
  }
}

@JsonSerializable()
class MerchantRating {
  final double averageRating;
  final int totalReviews;
  final Map<int, int>? reviewsByRating;

  const MerchantRating({
    required this.averageRating,
    required this.totalReviews,
    this.reviewsByRating,
  });

  factory MerchantRating.fromJson(Map<String, dynamic> json) =>
      _$MerchantRatingFromJson(json);

  Map<String, dynamic> toJson() => _$MerchantRatingToJson(this);
}
