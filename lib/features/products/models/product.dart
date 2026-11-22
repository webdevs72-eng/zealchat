
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'product.g.dart';

enum ProductType {
  physical,
  digital,
}

extension ProductTypeExtension on ProductType {
  String toJson() {
    switch (this) {
      case ProductType.physical:
        return 'physical';
      case ProductType.digital:
        return 'digital';
    }
  }

  static ProductType fromJson(String json) {
    switch (json) {
      case 'physical':
        return ProductType.physical;
      case 'digital':
        return ProductType.digital;
      default:
        return ProductType.physical;
    }
  }
}

@JsonSerializable()
class Product {
  final String id;
  @JsonKey(name: 'merchant_id')
  final String merchantId;
  @JsonKey(name: 'category_id')
  final String? categoryId;
  final String name;
  final String slug;
  final String? description;
  final double price;
  @JsonKey(name: 'stock_quantity')
  final int stockQuantity;
  @JsonKey(name: 'product_type', fromJson: _typeFromJson, toJson: _typeToJson)
  final ProductType productType;
  @JsonKey(name: 'is_featured')
  final bool isFeatured;
  @JsonKey(name: 'is_active')
  final bool isActive;
  final double rating;
  @JsonKey(name: 'total_reviews')
  final int totalReviews;
  final List<String> images;
  final List<String> tags;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  Product({
    required this.id,
    required this.merchantId,
    this.categoryId,
    required this.name,
    required this.slug,
    this.description,
    required this.price,
    this.stockQuantity = 0,
    this.productType = ProductType.physical,
    this.isFeatured = false,
    this.isActive = true,
    this.rating = 0.0,
    this.totalReviews = 0,
    this.images = const [],
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    try {
      return _$ProductFromJson(json);
    } catch (e) {
      // Handle null/missing required fields with defaults
      return Product(
        id: json['id'] as String? ?? '',
        merchantId: json['merchant_id'] as String? ?? '',
        categoryId: json['category_id'] as String?,
        name: json['name'] as String? ?? 'Unknown',
        slug: json['slug'] as String? ?? 'unknown',
        description: json['description'] as String?,
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        stockQuantity: json['stock_quantity'] as int? ?? 0,
        productType: _typeFromJson(json['product_type'] as String? ?? 'physical'),
        isFeatured: json['is_featured'] as bool? ?? false,
        isActive: json['is_active'] as bool? ?? true,
        rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
        totalReviews: json['total_reviews'] as int? ?? 0,
        images: (json['images'] as List<dynamic>?)?.cast<String>() ?? [],
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$ProductToJson(this);

  static ProductType _typeFromJson(String json) =>
      ProductTypeExtension.fromJson(json);

  static String _typeToJson(ProductType type) => type.toJson();
}
