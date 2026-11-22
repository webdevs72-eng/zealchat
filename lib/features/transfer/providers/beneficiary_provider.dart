/// Beneficiary Provider
/// 
/// State management for saved beneficiaries

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/beneficiary.dart';

class BeneficiaryProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<Beneficiary> _beneficiaries = [];
  bool _loading = false;
  String? _error;

  List<Beneficiary> get beneficiaries => _beneficiaries;
  bool get loading => _loading;
  String? get error => _error;
  bool get hasBeneficiaries => _beneficiaries.isNotEmpty;

  /// Load user's saved beneficiaries
  Future<void> loadBeneficiaries() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('beneficiaries')
          .where('user_id', isEqualTo: user.uid)
          .orderBy('last_used_at', descending: true)
          .get();

      _beneficiaries = snapshot.docs
          .map((doc) => Beneficiary.fromFirestore(doc))
          .toList();

      _error = null;
    } catch (e) {
      _error = 'Failed to load beneficiaries: $e';
      debugPrint('Error loading beneficiaries: $_error');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Delete a beneficiary
  Future<bool> deleteBeneficiary(String beneficiaryId) async {
    try {
      await _firestore.collection('beneficiaries').doc(beneficiaryId).delete();

      _beneficiaries.removeWhere((b) => b.id == beneficiaryId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete beneficiary: $e';
      debugPrint('Error deleting beneficiary: $_error');
      notifyListeners();
      return false;
    }
  }

  /// Update beneficiary nickname
  Future<bool> updateBeneficiaryNickname(
    String beneficiaryId,
    String newNickname,
  ) async {
    if (newNickname.trim().isEmpty) {
      _error = 'Nickname cannot be empty';
      notifyListeners();
      return false;
    }

    try {
      await _firestore.collection('beneficiaries').doc(beneficiaryId).update({
        'nickname': newNickname.trim(),
      });

      // Update local list
      final index = _beneficiaries.indexWhere((b) => b.id == beneficiaryId);
      if (index != -1) {
        _beneficiaries[index] = _beneficiaries[index].copyWith(
          nickname: newNickname.trim(),
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      _error = 'Failed to update beneficiary: $e';
      debugPrint('Error updating beneficiary: $_error');
      notifyListeners();
      return false;
    }
  }

  /// Update last used timestamp for a beneficiary
  Future<void> updateLastUsed(String beneficiaryId) async {
    try {
      await _firestore.collection('beneficiaries').doc(beneficiaryId).update({
        'last_used_at': FieldValue.serverTimestamp(),
      });

      // Reload beneficiaries to reflect new order
      await loadBeneficiaries();
    } catch (e) {
      debugPrint('Error updating last used: $e');
      // Don't show error to user for this non-critical operation
    }
  }

  /// Search beneficiaries by name, nickname, or account number
  List<Beneficiary> searchBeneficiaries(String query) {
    if (query.trim().isEmpty) {
      return _beneficiaries;
    }

    final lowercaseQuery = query.toLowerCase();

    return _beneficiaries.where((beneficiary) {
      return beneficiary.nickname.toLowerCase().contains(lowercaseQuery) ||
          beneficiary.accountName.toLowerCase().contains(lowercaseQuery) ||
          beneficiary.accountNumber.contains(query) ||
          beneficiary.bankName.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  /// Check if an account is already saved
  bool isAccountSaved(String accountNumber, String bankCode) {
    return _beneficiaries.any(
      (b) => b.accountNumber == accountNumber && b.bankCode == bankCode,
    );
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
