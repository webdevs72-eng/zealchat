import 'package:flutter/material.dart';

/// Canonical Bill Types (matches backend exactly)
/// 
/// BREAKING CHANGE from old system:
/// - 'electricity' → 'power'
/// - 'cable' → 'tv'
enum BillType {
  airtime,
  data,
  power,
  tv,
  rechargePin,
}

extension BillTypeExtension on BillType {
  /// Backend API value (snake_case)
  String get value {
    switch (this) {
      case BillType.airtime:
        return 'airtime';
      case BillType.data:
        return 'data';
      case BillType.power:
        return 'power';
      case BillType.tv:
        return 'tv';
      case BillType.rechargePin:
        return 'recharge_pin';
    }
  }
  
  /// User-facing display name
  String get displayName {
    switch (this) {
      case BillType.airtime:
        return 'Airtime Top-Up';
      case BillType.data:
        return 'Data Bundle';
      case BillType.power:
        return 'Electricity Payment';
      case BillType.tv:
        return 'Cable TV Subscription';
      case BillType.rechargePin:
        return 'Recharge Card Printing';
    }
  }
  
  /// Icon for UI
  IconData get icon {
    switch (this) {
      case BillType.airtime:
        return Icons.phone;
      case BillType.data:
        return Icons.wifi;
      case BillType.power:
        return Icons.bolt;
      case BillType.tv:
        return Icons.tv;
      case BillType.rechargePin:
        return Icons.print_rounded;
    }
  }
  
  /// Parse from backend string value
  static BillType? fromString(String value) {
    switch (value) {
      case 'airtime':
        return BillType.airtime;
      case 'data':
        return BillType.data;
      case 'power':
        return BillType.power;
      case 'tv':
        return BillType.tv;
      case 'recharge_pin':
        return BillType.rechargePin;
      default:
        return null;
    }
  }
  
  /// Migrate from legacy BillCategory
  static BillType? fromLegacy(String legacy) {
    switch (legacy.toLowerCase()) {
      case 'airtime':
        return BillType.airtime;
      case 'data':
        return BillType.data;
      case 'electricity':
      case 'power':
        return BillType.power;
      case 'cable':
      case 'cable_tv':
      case 'tv':
        return BillType.tv;
      case 'recharge_pin':
      case 'recharge_card':
        return BillType.rechargePin;
      default:
        return null;
    }
  }
}


  /// Parse from string value
  static BillType? fromString(String? value) {
    if (value == null) return null;
    switch (value.toLowerCase()) {
      case 'airtime':
        return BillType.airtime;
      case 'data':
        return BillType.data;
      case 'power':
      case 'electricity':
        return BillType.power;
      case 'tv':
      case 'cable':
        return BillType.tv;
      case 'recharge_pin':
      case 'rechargepin':
        return BillType.rechargePin;
      default:
        return null;
    }
  }
