import 'package:cloud_firestore/cloud_firestore.dart';

enum ZealPointEarnMode {
  percentage,
  fixed,
}

class BillTypeZealPointConfig {
  final bool enabled;
  final ZealPointEarnMode earnMode;
  final double earnValue;
  final double? minPointsEarned;
  final double? maxPointsEarned;

  BillTypeZealPointConfig({
    required this.enabled,
    required this.earnMode,
    required this.earnValue,
    this.minPointsEarned,
    this.maxPointsEarned,
  });

  factory BillTypeZealPointConfig.fromMap(Map<String, dynamic> map) {
    return BillTypeZealPointConfig(
      enabled: map['enabled'] as bool? ?? true,
      earnMode: map['earn_mode'] == 'percentage'
          ? ZealPointEarnMode.percentage
          : ZealPointEarnMode.fixed,
      earnValue: (map['earn_value'] as num).toDouble(),
      minPointsEarned: (map['min_points_earned'] as num?)?.toDouble(),
      maxPointsEarned: (map['max_points_earned'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enabled': enabled,
      'earn_mode': earnMode == ZealPointEarnMode.percentage ? 'percentage' : 'fixed',
      'earn_value': earnValue,
      if (minPointsEarned != null) 'min_points_earned': minPointsEarned,
      if (maxPointsEarned != null) 'max_points_earned': maxPointsEarned,
    };
  }
}

class ZealPointSettings {
  final bool systemEnabled;
  final bool allowRedemption;
  final double redemptionRate;
  final double minRedemptionPoints;
  final double maxRedemptionPercentage;
  final BillTypeZealPointConfig airtime;
  final BillTypeZealPointConfig data;
  final BillTypeZealPointConfig electricity;
  final BillTypeZealPointConfig cableTv;
  final double totalPointsInCirculation;
  final double totalPointsEarnedAllTime;
  final double totalPointsSpentAllTime;
  final double totalPointsGiftedAllTime;
  final DateTime lastUpdated;
  final String? updatedBy;

  ZealPointSettings({
    required this.systemEnabled,
    required this.allowRedemption,
    required this.redemptionRate,
    required this.minRedemptionPoints,
    required this.maxRedemptionPercentage,
    required this.airtime,
    required this.data,
    required this.electricity,
    required this.cableTv,
    required this.totalPointsInCirculation,
    required this.totalPointsEarnedAllTime,
    required this.totalPointsSpentAllTime,
    required this.totalPointsGiftedAllTime,
    required this.lastUpdated,
    this.updatedBy,
  });

  factory ZealPointSettings.fromMap(Map<String, dynamic> map) {
    // Helper to safely convert nested maps
    Map<String, dynamic> castMap(dynamic value) {
      if (value == null) return _defaultConfig();
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return _defaultConfig();
    }
    
    // Helper to safely parse timestamp/date
    DateTime parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.parse(value);
      if (value is Map) {
        // Handle Firestore Timestamp-like objects
        final seconds = value['_seconds'] ?? value['seconds'];
        if (seconds is int) {
          return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
        }
      }
      return DateTime.now();
    }
    
    return ZealPointSettings(
      systemEnabled: map['system_enabled'] as bool? ?? true,
      allowRedemption: map['allow_redemption'] as bool? ?? true,
      redemptionRate: (map['redemption_rate'] as num? ?? 10).toDouble(),
      minRedemptionPoints: (map['min_redemption_points'] as num? ?? 100).toDouble(),
      maxRedemptionPercentage:
          (map['max_redemption_percentage'] as num? ?? 50).toDouble(),
      airtime: BillTypeZealPointConfig.fromMap(castMap(map['airtime'])),
      data: BillTypeZealPointConfig.fromMap(castMap(map['data'])),
      electricity: BillTypeZealPointConfig.fromMap(castMap(map['electricity'])),
      cableTv: BillTypeZealPointConfig.fromMap(castMap(map['cable_tv'])),
      totalPointsInCirculation:
          (map['total_points_in_circulation'] as num? ?? 0).toDouble(),
      totalPointsEarnedAllTime:
          (map['total_points_earned_all_time'] as num? ?? 0).toDouble(),
      totalPointsSpentAllTime:
          (map['total_points_spent_all_time'] as num? ?? 0).toDouble(),
      totalPointsGiftedAllTime:
          (map['total_points_gifted_all_time'] as num? ?? 0).toDouble(),
      lastUpdated: parseDateTime(map['last_updated']),
      updatedBy: map['updated_by'] as String?,
    );
  }

  static Map<String, dynamic> _defaultConfig() {
    return {
      'enabled': true,
      'earn_mode': 'percentage',
      'earn_value': 2.0,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'system_enabled': systemEnabled,
      'allow_redemption': allowRedemption,
      'redemption_rate': redemptionRate,
      'min_redemption_points': minRedemptionPoints,
      'max_redemption_percentage': maxRedemptionPercentage,
      'airtime': airtime.toMap(),
      'data': data.toMap(),
      'electricity': electricity.toMap(),
      'cable_tv': cableTv.toMap(),
      'total_points_in_circulation': totalPointsInCirculation,
      'total_points_earned_all_time': totalPointsEarnedAllTime,
      'total_points_spent_all_time': totalPointsSpentAllTime,
      'total_points_gifted_all_time': totalPointsGiftedAllTime,
      'last_updated': Timestamp.fromDate(lastUpdated),
      if (updatedBy != null) 'updated_by': updatedBy,
    };
  }
}
