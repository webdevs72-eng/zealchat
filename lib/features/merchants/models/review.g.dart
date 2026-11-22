// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Review _$ReviewFromJson(Map<String, dynamic> json) => Review(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  merchantId: json['merchant_id'] as String,
  orderId: json['order_id'] as String,
  rating: (json['rating'] as num).toInt(),
  title: json['title'] as String?,
  comment: json['comment'] as String?,
  isVerifiedPurchase: json['is_verified_purchase'] as bool,
  helpfulCount: (json['helpful_count'] as num?)?.toInt() ?? 0,
  unhelpfulCount: (json['unhelpful_count'] as num?)?.toInt() ?? 0,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$ReviewToJson(Review instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'merchant_id': instance.merchantId,
  'order_id': instance.orderId,
  'rating': instance.rating,
  'title': instance.title,
  'comment': instance.comment,
  'is_verified_purchase': instance.isVerifiedPurchase,
  'helpful_count': instance.helpfulCount,
  'unhelpful_count': instance.unhelpfulCount,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
};

MerchantRating _$MerchantRatingFromJson(Map<String, dynamic> json) =>
    MerchantRating(
      averageRating: (json['averageRating'] as num).toDouble(),
      totalReviews: (json['totalReviews'] as num).toInt(),
      reviewsByRating: (json['reviewsByRating'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(int.parse(k), (e as num).toInt()),
      ),
    );

Map<String, dynamic> _$MerchantRatingToJson(MerchantRating instance) =>
    <String, dynamic>{
      'averageRating': instance.averageRating,
      'totalReviews': instance.totalReviews,
      'reviewsByRating': instance.reviewsByRating?.map(
        (k, e) => MapEntry(k.toString(), e),
      ),
    };
