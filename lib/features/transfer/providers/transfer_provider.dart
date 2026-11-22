/// Transfer Provider
/// 
/// State management for bank transfer operations

import 'package:flutter/foundation.dart';
import '../models/bank.dart';
import '../models/transfer_request.dart';
import '../models/transfer_result.dart';
import '../services/transfer_service.dart';

class TransferProvider with ChangeNotifier {
  final TransferService _service = TransferService();

  // Banks list
  List<Bank> _banks = [];
  bool _loadingBanks = false;
  String? _banksError;

  // Account resolution
  bool _resolvingAccount = false;
  String? _resolvedAccountName;
  String? _accountResolutionError;

  // Transfer state
  bool _transferring = false;
  TransferResult? _lastTransferResult;
  String? _transferError;

  // Current transfer form data
  Bank? _selectedBank;
  String _accountNumber = '';
  double _amount = 0.0;
  String _narration = '';
  bool _saveBeneficiary = false;
  String _beneficiaryNickname = '';

  // Getters
  List<Bank> get banks => _banks;
  bool get loadingBanks => _loadingBanks;
  String? get banksError => _banksError;

  bool get resolvingAccount => _resolvingAccount;
  String? get resolvedAccountName => _resolvedAccountName;
  String? get accountResolutionError => _accountResolutionError;

  bool get transferring => _transferring;
  TransferResult? get lastTransferResult => _lastTransferResult;
  String? get transferError => _transferError;

  Bank? get selectedBank => _selectedBank;
  String get accountNumber => _accountNumber;
  double get amount => _amount;
  String get narration => _narration;
  bool get saveBeneficiary => _saveBeneficiary;
  String get beneficiaryNickname => _beneficiaryNickname;

  bool get canProceedToSummary {
    return _selectedBank != null &&
        _accountNumber.length == 10 &&
        _resolvedAccountName != null &&
        _amount > 0;
  }

  /// Load banks list
  Future<void> loadBanks() async {
    if (_banks.isNotEmpty) {
      return; // Already loaded
    }

    _loadingBanks = true;
    _banksError = null;
    notifyListeners();

    try {
      _banks = await _service.getBanks();
      _banks.sort((a, b) => a.name.compareTo(b.name)); // Sort alphabetically
      _banksError = null;
    } catch (e) {
      _banksError = e.toString().replaceAll('Exception:', '').trim();
      debugPrint('Error loading banks: $_banksError');
    } finally {
      _loadingBanks = false;
      notifyListeners();
    }
  }

  /// Set selected bank
  void setSelectedBank(Bank? bank) {
    _selectedBank = bank;
    // Clear resolved account when bank changes
    _resolvedAccountName = null;
    _accountResolutionError = null;
    notifyListeners();
  }

  /// Set account number
  void setAccountNumber(String value) {
    _accountNumber = value;
    // Clear resolved account when account number changes
    if (_accountNumber.length != 10) {
      _resolvedAccountName = null;
      _accountResolutionError = null;
    }
    notifyListeners();
  }

  /// Set amount
  void setAmount(double value) {
    _amount = value;
    notifyListeners();
  }

  /// Set narration
  void setNarration(String value) {
    _narration = value;
    notifyListeners();
  }

  /// Set save beneficiary flag
  void setSaveBeneficiary(bool value) {
    _saveBeneficiary = value;
    notifyListeners();
  }

  /// Set beneficiary nickname
  void setBeneficiaryNickname(String value) {
    _beneficiaryNickname = value;
    notifyListeners();
  }

  /// Resolve account number
  Future<bool> resolveAccount() async {
    if (_selectedBank == null || _accountNumber.length != 10) {
      return false;
    }

    _resolvingAccount = true;
    _resolvedAccountName = null;
    _accountResolutionError = null;
    notifyListeners();

    try {
      final result = await _service.resolveAccount(
        accountNumber: _accountNumber,
        bankCode: _selectedBank!.code,
      );

      _resolvedAccountName = result['accountName'] as String;
      _accountResolutionError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _accountResolutionError = e.toString().replaceAll('Exception:', '').trim();
      _resolvedAccountName = null;
      debugPrint('Error resolving account: $_accountResolutionError');
      notifyListeners();
      return false;
    } finally {
      _resolvingAccount = false;
      notifyListeners();
    }
  }

  /// Initiate transfer
  Future<bool> initiateTransfer(String pin) async {
    if (!canProceedToSummary || _resolvedAccountName == null) {
      return false;
    }

    _transferring = true;
    _transferError = null;
    _lastTransferResult = null;
    notifyListeners();

    try {
      final request = TransferRequest(
        amount: _amount,
        accountNumber: _accountNumber,
        accountName: _resolvedAccountName!,
        bankCode: _selectedBank!.code,
        bankName: _selectedBank!.name,
        narration: _narration.isEmpty ? null : _narration,
        pin: pin,
        saveBeneficiary: _saveBeneficiary,
        beneficiaryNickname: _saveBeneficiary && _beneficiaryNickname.isNotEmpty
            ? _beneficiaryNickname
            : null,
      );

      _lastTransferResult = await _service.initiateTransfer(request);
      _transferError = null;
      
      // Clear form after successful transfer
      clearForm();
      
      notifyListeners();
      return true;
    } catch (e) {
      _transferError = e.toString().replaceAll('Exception:', '').trim();
      debugPrint('Transfer error: $_transferError');
      notifyListeners();
      return false;
    } finally {
      _transferring = false;
      notifyListeners();
    }
  }

  /// Load beneficiary data into form
  void loadBeneficiaryData({
    required Bank bank,
    required String accountNumber,
    required String accountName,
  }) {
    _selectedBank = bank;
    _accountNumber = accountNumber;
    _resolvedAccountName = accountName;
    _accountResolutionError = null;
    notifyListeners();
  }

  /// Clear form data
  void clearForm() {
    _selectedBank = null;
    _accountNumber = '';
    _amount = 0.0;
    _narration = '';
    _resolvedAccountName = null;
    _accountResolutionError = null;
    _saveBeneficiary = false;
    _beneficiaryNickname = '';
    notifyListeners();
  }

  /// Clear errors
  void clearErrors() {
    _banksError = null;
    _accountResolutionError = null;
    _transferError = null;
    notifyListeners();
  }

  /// Clear transfer result
  void clearTransferResult() {
    _lastTransferResult = null;
    notifyListeners();
  }
}
