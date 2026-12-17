import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/zealpoint_balance.dart';
import '../../../core/models/zealpoint_transaction.dart';
import '../../../core/models/zealpoint_settings.dart';
import '../../../core/services/railway_api_service.dart';

class ZealPointService {
  final RailwayApiService _api = RailwayApiService();

  /// Get user's ZealPoint balance
  Future<ZealPointBalance> getBalance({String? userId}) async {
    try {
      final result = await _api.call('zealpoints/getBalance', data: {
        if (userId != null) 'user_id': userId,
      });

      final data = result['data'] as Map<String, dynamic>;
      return ZealPointBalance(
        userId: userId ?? '',
        balance: (data['balance'] as num).toDouble(),
        totalEarned: (data['total_earned'] as num).toDouble(),
        totalSpent: (data['total_spent'] as num).toDouble(),
        totalGifted: (data['total_gifted'] as num).toDouble(),
        totalRevoked: 0,
        lastUpdated: DateTime.now(),
        createdAt: DateTime.now(),
      );
    } catch (e) {
      throw Exception('Failed to get ZealPoint balance: $e');
    }
  }

  /// Get user's ZealPoint transaction history
  Future<List<ZealPointTransaction>> getTransactions({
    String? userId,
    int limit = 50,
    String? startAfter,
    ZealPointTransactionType? type,
  }) async {
    try {
      final result = await _api.call('zealpoints/getTransactions', data: {
        if (userId != null) 'user_id': userId,
        'limit': limit,
        if (startAfter != null) 'start_after': startAfter,
        if (type != null) 'type': type.name,
      });

      final data = result['data'] as Map<String, dynamic>;
      final transactionsList = data['transactions'] as List;

      return transactionsList
          .map((tx) => ZealPointTransaction.fromMap(
                tx['id'] as String,
                Map<String, dynamic>.from(tx),
              ))
          .toList();
    } catch (e) {
      throw Exception('Failed to get ZealPoint transactions: $e');
    }
  }

  /// Calculate discount for points
  Future<Map<String, dynamic>> calculateDiscount({
    required double billAmount,
    required double pointsToUse,
  }) async {
    try {
      final result = await _api.call('zealpoints/calculateDiscount', data: {
        'bill_amount': billAmount,
        'points_to_use': pointsToUse,
      });

      return result['data'] as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to calculate discount: $e');
    }
  }

  /// Gift points (admin only)
  Future<Map<String, dynamic>> giftPoints({
    required String userId,
    required double amount,
    String? note,
  }) async {
    try {
      final result = await _api.call('zealpoints/gift', data: {
        'user_id': userId,
        'amount': amount,
        if (note != null) 'note': note,
      });

      return result['data'] as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to gift points: $e');
    }
  }

  /// Revoke points (admin only)
  Future<Map<String, dynamic>> revokePoints({
    required String userId,
    required double amount,
    String? note,
  }) async {
    try {
      final result = await _api.call('zealpoints/revoke', data: {
        'user_id': userId,
        'amount': amount,
        if (note != null) 'note': note,
      });

      return result['data'] as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to revoke points: $e');
    }
  }

  /// Get ZealPoint statistics (admin only)
  Future<Map<String, dynamic>> getStats({
    String? date,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final result = await _api.call('zealpoints/getStats', data: {
        if (date != null) 'date': date,
        if (startDate != null) 'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
      });

      return result['data'] as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to get ZealPoint stats: $e');
    }
  }

  /// Update ZealPoint settings (admin only)
  Future<ZealPointSettings> updateSettings({
    bool? systemEnabled,
    bool? allowRedemption,
    double? redemptionRate,
    double? minRedemptionPoints,
    double? maxRedemptionPercentage,
    Map<String, dynamic>? airtime,
    Map<String, dynamic>? data,
    Map<String, dynamic>? electricity,
    Map<String, dynamic>? cableTv,
  }) async {
    try {
      final result = await _api.call('zealpoints/updateSettings', data: {
        if (systemEnabled != null) 'system_enabled': systemEnabled,
        if (allowRedemption != null) 'allow_redemption': allowRedemption,
        if (redemptionRate != null) 'redemption_rate': redemptionRate,
        if (minRedemptionPoints != null)
          'min_redemption_points': minRedemptionPoints,
        if (maxRedemptionPercentage != null)
          'max_redemption_percentage': maxRedemptionPercentage,
        if (airtime != null) 'airtime': airtime,
        if (data != null) 'data': data,
        if (electricity != null) 'electricity': electricity,
        if (cableTv != null) 'cable_tv': cableTv,
      });

      // Get settings from response data
      final responseData = result['data'] as Map<String, dynamic>;
      final settingsData = responseData['settings'] as Map<String, dynamic>;
      
      return ZealPointSettings.fromMap(settingsData);
    } catch (e) {
      throw Exception('Failed to update ZealPoint settings: $e');
    }
  }

  /// Get ZealPoint settings
  Future<ZealPointSettings?> getSettings() async {
    try {
      // Load settings from Firestore
      final firestore = FirebaseFirestore.instance;
      final settingsDoc = await firestore
          .collection('admin_settings')
          .doc('zealpoint_settings')
          .get();
      
      if (settingsDoc.exists) {
        final data = settingsDoc.data()!;
        // Convert any nested maps to Map<String, dynamic>
        final convertedData = _convertNestedMaps(data);
        return ZealPointSettings.fromMap(convertedData);
      }
      
      return null;
    } catch (e) {
      throw Exception('Failed to get ZealPoint settings: $e');
    }
  }

  /// Helper to convert nested maps from Firestore
  Map<String, dynamic> _convertNestedMaps(Map<String, dynamic> data) {
    final result = <String, dynamic>{};
    
    data.forEach((key, value) {
      if (value is Map && value is! Map<String, dynamic>) {
        result[key] = Map<String, dynamic>.from(value);
      } else {
        result[key] = value;
      }
    });
    
    return result;
  }
}
