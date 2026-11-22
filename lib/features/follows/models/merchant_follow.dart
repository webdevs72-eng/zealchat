
import 'package:json_annotation/json_annotation.dart';

part 'merchant_follow.g.dart';

@JsonSerializable()
class MerchantFollow {
  final String id;
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'merchant_id')
  final String merchantId;
  @JsonKey(name: 'followed_at')
  final DateTime followedAt;

  MerchantFollow({
    required this.id,
    required this.userId,
    required this.merchantId,
    required this.followedAt,
  });

  factory MerchantFollow.fromJson(Map<String, dynamic> json) =>
      _$MerchantFollowFromJson(json);

  Map<String, dynamic> toJson() => _$MerchantFollowToJson(this);
}
