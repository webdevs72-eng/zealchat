import 'package:cloud_firestore/cloud_firestore.dart';

class MerchantFollow {
  final String id;
  final String userId;
  final String merchantId;
  final DateTime followedAt;

  MerchantFollow({
    required this.id,
    required this.userId,
    required this.merchantId,
    required this.followedAt,
  });

  factory MerchantFollow.fromJson(Map<String, dynamic> json) {
    final followedAtValue = json['followed_at'];
    DateTime followedAt;
    if (followedAtValue is Timestamp) {
      followedAt = followedAtValue.toDate();
    } else if (followedAtValue is String) {
      followedAt = DateTime.parse(followedAtValue);
    } else {
      followedAt = DateTime.now();
    }

    return MerchantFollow(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      merchantId: json['merchant_id'] as String,
      followedAt: followedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'merchant_id': merchantId,
      'followed_at': Timestamp.fromDate(followedAt),
    };
  }
}
