
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'wishlist_item.g.dart';

@JsonSerializable()
class WishlistItem {
  final String id;
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'product_id')
  final String productId;
  @JsonKey(name: 'added_at')
  final DateTime addedAt;

  WishlistItem({
    required this.id,
    required this.userId,
    required this.productId,
    required this.addedAt,
  });

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    try {
      return _$WishlistItemFromJson(json);
    } catch (e) {
      return WishlistItem(
        id: json['id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        productId: json['product_id'] as String? ?? '',
        addedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['added_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$WishlistItemToJson(this);
}
