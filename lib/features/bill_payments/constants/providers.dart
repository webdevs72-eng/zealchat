/**
 * Providers Constants
 * 
 * Lists of all service providers:
 * - Mobile networks
 * - Cable TV providers
 * - Electricity discos
 * - Betting providers
 */

import 'package:flutter/material.dart';

/// Mobile Networks
class MobileNetworks {
  static const List<NetworkInfo> all = [
    NetworkInfo(
      id: 'mtn',
      name: 'MTN',
      displayName: 'MTN Nigeria',
      color: Color(0xFFFFCC00),
    ),
    NetworkInfo(
      id: 'airtel',
      name: 'Airtel',
      displayName: 'Airtel Nigeria',
      color: Color(0xFFED1C24),
    ),
    NetworkInfo(
      id: 'glo',
      name: 'Glo',
      displayName: 'Glo Mobile',
      color: Color(0xFF00A650),
    ),
    NetworkInfo(
      id: '9mobile',
      name: '9mobile',
      displayName: '9mobile',
      color: Color(0xFF006F3C),
    ),
  ];

  static NetworkInfo? findById(String id) {
    try {
      return all.firstWhere((n) => n.id.toLowerCase() == id.toLowerCase());
    } catch (_) {
      return null;
    }
  }

  static NetworkInfo? findByName(String name) {
    try {
      return all.firstWhere((n) => n.name.toLowerCase() == name.toLowerCase());
    } catch (_) {
      return null;
    }
  }
}

class NetworkInfo {
  final String id;
  final String name;
  final String displayName;
  final Color color;

  const NetworkInfo({
    required this.id,
    required this.name,
    required this.displayName,
    required this.color,
  });
}

/// Cable TV Providers
class CableProviders {
  static const List<CableInfo> all = [
    CableInfo(
      id: 'dstv',
      name: 'DSTV',
      displayName: 'DSTV',
      color: Color(0xFF003DA5),
    ),
    CableInfo(
      id: 'gotv',
      name: 'GOtv',
      displayName: 'GOtv',
      color: Color(0xFFE30613),
    ),
    CableInfo(
      id: 'startimes',
      name: 'Startimes',
      displayName: 'Startimes',
      color: Color(0xFF0066B3),
    ),
  ];

  static CableInfo? findById(String id) {
    try {
      return all.firstWhere((c) => c.id.toLowerCase() == id.toLowerCase());
    } catch (_) {
      return null;
    }
  }
}

class CableInfo {
  final String id;
  final String name;
  final String displayName;
  final Color color;

  const CableInfo({
    required this.id,
    required this.name,
    required this.displayName,
    required this.color,
  });
}

/// Electricity Distribution Companies (Discos)
class ElectricityDiscos {
  static const List<DiscoInfo> all = [
    DiscoInfo(
      id: 'ikedc',
      name: 'IKEDC',
      displayName: 'Ikeja Electric',
      color: Color(0xFF0066CC),
    ),
    DiscoInfo(
      id: 'ekedc',
      name: 'EKEDC',
      displayName: 'Eko Electric',
      color: Color(0xFFE31E24),
    ),
    DiscoInfo(
      id: 'aedc',
      name: 'AEDC',
      displayName: 'Abuja Electric',
      color: Color(0xFF006837),
    ),
    DiscoInfo(
      id: 'phedc',
      name: 'PHEDC',
      displayName: 'Port Harcourt Electric',
      color: Color(0xFF00529B),
    ),
    DiscoInfo(
      id: 'kaedc',
      name: 'KAEDC',
      displayName: 'Kaduna Electric',
      color: Color(0xFFDA291C),
    ),
    DiscoInfo(
      id: 'kedc',
      name: 'KEDC',
      displayName: 'Kano Electric',
      color: Color(0xFF003DA5),
    ),
    DiscoInfo(
      id: 'ibedc',
      name: 'IBEDC',
      displayName: 'Ibadan Electric',
      color: Color(0xFF8CC63F),
    ),
    DiscoInfo(
      id: 'jedc',
      name: 'JEDC',
      displayName: 'Jos Electric',
      color: Color(0xFF00A99D),
    ),
  ];

  static DiscoInfo? findById(String id) {
    try {
      return all.firstWhere((d) => d.id.toLowerCase() == id.toLowerCase());
    } catch (_) {
      return null;
    }
  }
}

class DiscoInfo {
  final String id;
  final String name;
  final String displayName;
  final Color color;

  const DiscoInfo({
    required this.id,
    required this.name,
    required this.displayName,
    required this.color,
  });
}

/// Betting Providers
class BettingProviders {
  static const List<BettingInfo> all = [
    BettingInfo(
      id: 'bet9ja',
      name: 'Bet9ja',
      displayName: 'Bet9ja',
      color: Color(0xFF00A859),
    ),
    BettingInfo(
      id: '1xbet',
      name: '1xBet',
      displayName: '1xBet',
      color: Color(0xFF003DA5),
    ),
    BettingInfo(
      id: 'sportybet',
      name: 'SportyBet',
      displayName: 'SportyBet',
      color: Color(0xFFFF6600),
    ),
    BettingInfo(
      id: 'betking',
      name: 'BetKing',
      displayName: 'BetKing',
      color: Color(0xFFFFD700),
    ),
    BettingInfo(
      id: 'nairabet',
      name: 'NairaBet',
      displayName: 'NairaBet',
      color: Color(0xFF006633),
    ),
  ];

  static BettingInfo? findById(String id) {
    try {
      return all.firstWhere((b) => b.id.toLowerCase() == id.toLowerCase());
    } catch (_) {
      return null;
    }
  }
}

class BettingInfo {
  final String id;
  final String name;
  final String displayName;
  final Color color;

  const BettingInfo({
    required this.id,
    required this.name,
    required this.displayName,
    required this.color,
  });
}

// Alias for backwards compatibility
typedef CableTvProviders = CableProviders;
