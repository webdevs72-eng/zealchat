/// Transfer Service
/// 
/// Handles all bank transfer operations via Cloud Functions

import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/bank.dart';
import '../models/transfer_request.dart';
import '../models/transfer_result.dart';

class TransferService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get list of Nigerian banks
  /// Reads from Firestore cache for performance and cost optimization
  /// Falls back to Cloud Function if cache is empty or stale (older than 7 days)
  Future<List<Bank>> getBanks() async {
    try {
      // First, try to get banks from Firestore cache
      final cacheDoc = await _firestore
          .collection('system_cache')
          .doc('nigerian_banks')
          .get();

      if (cacheDoc.exists) {
        final data = cacheDoc.data();
        if (data != null && data['banks'] != null) {
          // Check if cache is fresh (less than 7 days old)
          final cachedAt = data['cached_at'] as String?;
          if (cachedAt != null) {
            final cacheDate = DateTime.parse(cachedAt);
            final isStale = DateTime.now().difference(cacheDate).inDays > 7;
            
            if (!isStale) {
              // Use cached data
              final banksData = data['banks'] as List<dynamic>;
              return banksData.map((json) {
                final bankMap = Map<String, dynamic>.from(json as Map);
                return Bank.fromJson(bankMap);
              }).toList();
            }
          } else {
            // If no cached_at field, use the data anyway (backward compatibility)
            final banksData = data['banks'] as List<dynamic>;
            return banksData.map((json) {
              final bankMap = Map<String, dynamic>.from(json as Map);
              return Bank.fromJson(bankMap);
            }).toList();
          }
        }
      }

      // Cache is empty or stale, fetch from Cloud Function
      // Cloud Function will update the cache
      final result = await _functions.httpsCallable('listBanks').call();
      
      final rawData = result.data;
      final data = Map<String, dynamic>.from(rawData as Map);
      
      if (data['success'] == true) {
        final banksData = data['banks'] as List<dynamic>? ?? [];
        return banksData.map((json) {
          final bankMap = Map<String, dynamic>.from(json as Map);
          return Bank.fromJson(bankMap);
        }).toList();
      }
      
      throw Exception('Failed to fetch banks');
    } catch (e) {
      throw Exception('Failed to get banks: $e');
    }
  }

  /// Resolve account number to get account name
  Future<Map<String, dynamic>> resolveAccount({
    required String accountNumber,
    required String bankCode,
  }) async {
    try {
      final result = await _functions.httpsCallable('resolveAccountNumber').call({
        'accountNumber': accountNumber,
        'bankCode': bankCode,
      });
      
      // Handle the response data properly
      final rawData = result.data;
      final data = Map<String, dynamic>.from(rawData as Map);
      
      if (data['success'] == true) {
        return {
          'accountName': data['accountName'] as String,
          'accountNumber': data['accountNumber'] as String,
          'bankCode': data['bankCode'] as String,
        };
      }
      
      throw Exception('Account not found');
    } catch (e) {
      if (e.toString().contains('Account not found')) {
        throw Exception('Could not resolve account. Please check the account number and bank.');
      }
      throw Exception('Failed to resolve account: $e');
    }
  }

  /// Initiate bank transfer
  Future<TransferResult> initiateTransfer(TransferRequest request) async {
    try {
      final result = await _functions.httpsCallable('initiateTransfer').call(
        request.toJson(),
      );
      
      // Handle the response data properly
      final rawData = result.data;
      final data = Map<String, dynamic>.from(rawData as Map);
      
      if (data['success'] == true) {
        return TransferResult.fromJson(data);
      }
      
      throw Exception(data['message'] ?? 'Transfer failed');
    } catch (e) {
      // Handle specific error cases
      if (e.toString().contains('Insufficient balance')) {
        throw Exception('Insufficient balance for this transfer');
      } else if (e.toString().contains('Invalid PIN')) {
        throw Exception('Invalid PIN. Please try again.');
      } else if (e.toString().contains('Minimum withdrawal')) {
        throw Exception(e.toString().replaceAll('Exception:', '').trim());
      }
      
      throw Exception('Transfer failed: $e');
    }
  }
}
