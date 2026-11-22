import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/models/zealpoint_balance.dart';
import '../../../core/models/zealpoint_transaction.dart';
import '../../../core/models/zealpoint_settings.dart';

class ZealPointService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Get user's ZealPoint balance
  Future<ZealPointBalance> getBalance({String? userId}) async {
    try {
      final result = await _functions.httpsCallable('getZealPointBalance').call({
        if (userId != null) 'user_id': userId,
      });

      final data = Map<String, dynamic>.from(result.data);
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
      final result =
          await _functions.httpsCallable('getZealPointTransactions').call({
        if (userId != null) 'user_id': userId,
        'limit': limit,
        if (startAfter != null) 'start_after': startAfter,
        if (type != null) 'type': type.name,
      });

      final data = Map<String, dynamic>.from(result.data);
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
      final result =
          await _functions.httpsCallable('calculateZealPointDiscount').call({
        'bill_amount': billAmount,
        'points_to_use': pointsToUse,
      });

      return Map<String, dynamic>.from(result.data);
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
      final result = await _functions.httpsCallable('giftZealPoints').call({
        'user_id': userId,
        'amount': amount,
        if (note != null) 'note': note,
      });

      return Map<String, dynamic>.from(result.data);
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
      final result = await _functions.httpsCallable('revokeZealPoints').call({
        'user_id': userId,
        'amount': amount,
        if (note != null) 'note': note,
      });

      return Map<String, dynamic>.from(result.data);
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
      final result = await _functions.httpsCallable('getZealPointStats').call({
        if (date != null) 'date': date,
        if (startDate != null) 'start_date': startDate,
        if (endDate != null) 'end_date': endDate,
      });

      return Map<String, dynamic>.from(result.data);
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
      final result =
          await _functions.httpsCallable('updateZealPointSettings').call({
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

      // Safely convert the response data
      final responseData = result.data;
      final settingsRaw = responseData['settings'];
      
      // Convert Map<Object?, Object?> to Map<String, dynamic>
      Map<String, dynamic> settingsData;
      if (settingsRaw is Map<String, dynamic>) {
        settingsData = settingsRaw;
      } else if (settingsRaw is Map) {
        settingsData = Map<String, dynamic>.from(settingsRaw);
      } else {
        throw Exception('Invalid settings data type: ${settingsRaw.runtimeType}');
      }
      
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
