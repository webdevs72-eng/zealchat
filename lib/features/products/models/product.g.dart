// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Product _$ProductFromJson(Map<String, dynamic> json) => Product(
  id: json['id'] as String,
  merchantId: json['merchant_id'] as String,
  categoryId: json['category_id'] as String?,
  name: json['name'] as String,
  slug: json['slug'] as String,
  description: json['description'] as String?,
  price: (json['price'] as num).toDouble(),
  stockQuantity: (json['stock_quantity'] as num?)?.toInt() ?? 0,
  productType: json['product_type'] == null
      ? ProductType.physical
      : Product._typeFromJson(json['product_type'] as String),
  isFeatured: json['is_featured'] as bool? ?? false,
  isActive: json['is_active'] as bool? ?? true,
  rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
  totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
  images:
      (json['images'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$ProductToJson(Product instance) => <String, dynamic>{
  'id': instance.id,
  'merchant_id': instance.merchantId,
  'category_id': instance.categoryId,
  'name': instance.name,
  'slug': instance.slug,
  'description': instance.description,
  'price': instance.price,
  'stock_quantity': instance.stockQuantity,
  'product_type': Product._typeToJson(instance.productType),
  'is_featured': instance.isFeatured,
  'is_active': instance.isActive,
  'rating': instance.rating,
  'total_reviews': instance.totalReviews,
  'images': instance.images,
  'tags': instance.tags,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
};
