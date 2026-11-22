import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'product_review.g.dart';

@JsonSerializable()
class ProductReview {
  final String id;
  @JsonKey(name: 'product_id')
  final String productId;
  @JsonKey(name: 'order_id')
  final String orderId;
  @JsonKey(name: 'user_id')
  final String userId;
  final int rating;
  final String? title;
  final String? comment;
  @JsonKey(name: 'is_verified')
  final bool isVerified;
  @JsonKey(name: 'helpful_count')
  final int helpfulCount;
  final List<String> images;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  ProductReview({
    required this.id,
    required this.productId,
    required this.orderId,
    required this.userId,
    required this.rating,
    this.title,
    this.comment,
    this.isVerified = true,
    this.helpfulCount = 0,
    this.images = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    return ProductReview(
      id: _safeStringCast(json['id'], ''),
      productId: _safeStringCast(json['product_id'], ''),
      orderId: _safeStringCast(json['order_id'], ''),
      userId: _safeStringCast(json['user_id'], ''),
      rating: _safeIntCast(json['rating'], 5),
      title: _safeOptionalStringCast(json['title']),
      comment: _safeOptionalStringCast(json['comment']),
      isVerified: _safeBoolCast(json['is_verified'], true),
      helpfulCount: _safeIntCast(json['helpful_count'], 0),
      images: _safeListCast(json['images']),
      createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
      updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
    );
  }

  static String _safeStringCast(dynamic value, String defaultValue) {
    if (value == null) return defaultValue;
    if (value is String) return value;
    // Handle cases where numeric IDs are passed as int/double
    if (value is num) return value.toString();
    // Handle cases where boolean values are passed
    if (value is bool) return value.toString();
    return defaultValue;
  }

  static String? _safeOptionalStringCast(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    // Optional fields can convert numbers to strings if needed
    if (value is num) return value.toString();
    if (value is bool) return value.toString();
    return null;
  }

  static int _safeIntCast(dynamic value, int defaultValue) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    // Handle string representations of numbers
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
      final parsedDouble = double.tryParse(value);
      if (parsedDouble != null) return parsedDouble.toInt();
    }
    return defaultValue;
  }

  static bool _safeBoolCast(dynamic value, bool defaultValue) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    // Handle string representations of booleans
    if (value is String) {
      final lowerValue = value.toLowerCase();
      if (lowerValue == 'true' || lowerValue == '1' || lowerValue == 'yes') return true;
      if (lowerValue == 'false' || lowerValue == '0' || lowerValue == 'no') return false;
    }
    // Handle numeric representations (0 = false, anything else = true)
    if (value is num) {
      return value != 0;
    }
    return defaultValue;
  }

  static List<String> _safeListCast(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      try {
        return value.map((item) => _safeStringCast(item, '')).toList();
      } catch (e) {
        return [];
      }
    }
    // For non-list values, return empty list (don't try to convert)
    return [];
  }

  Map<String, dynamic> toJson() => _$ProductReviewToJson(this);
}
