
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'category.g.dart';

@JsonSerializable()
class Category {
  final String id;
  final String name;
  final String slug;
  @JsonKey(name: 'icon_url')
  final String? iconUrl;
  final String? description;
  @JsonKey(name: 'sort_order')
  final int sortOrder;
  @JsonKey(name: 'is_active')
  final bool isActive;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  Category({
    required this.id,
    required this.name,
    required this.slug,
    this.iconUrl,
    this.description,
    this.sortOrder = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    try {
      return _$CategoryFromJson(json);
    } catch (e) {
      // Handle null/missing required fields with defaults
      return Category(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? 'Unknown',
        slug: json['slug'] as String? ?? 'unknown',
        iconUrl: json['icon_url'] as String?,
        description: json['description'] as String?,
        sortOrder: json['sort_order'] as int? ?? 0,
        isActive: json['is_active'] as bool? ?? true,
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$CategoryToJson(this);
}
