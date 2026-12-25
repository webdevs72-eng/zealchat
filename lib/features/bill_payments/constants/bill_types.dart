/**
 * Bill Types Constants
 * 
 * Defines all available bill payment types
 */

/// Bill Category Enum
enum BillCategory {
  airtime,
  data,
  electricity,
  cableTv,
  betting,
  rechargePins,
  airtimeToCash,
  water,
  stablecoin,
  virtualCard;

  String get displayName {
    switch (this) {
      case BillCategory.airtime:
        return 'Airtime';
      case BillCategory.data:
        return 'Data';
      case BillCategory.electricity:
        return 'Electricity';
      case BillCategory.cableTv:
        return 'Cable TV';
      case BillCategory.betting:
        return 'Betting';
      case BillCategory.rechargePins:
        return 'Recharge Pins';
      case BillCategory.airtimeToCash:
        return 'Airtime to Cash';
      case BillCategory.water:
        return 'Water';
      case BillCategory.stablecoin:
        return 'Stablecoin';
      case BillCategory.virtualCard:
        return 'Virtual Card';
    }
  }

  String get route {
    switch (this) {
      case BillCategory.airtime:
        return '/bills/airtime';
      case BillCategory.data:
        return '/bills/data';
      case BillCategory.electricity:
        return '/bills/electricity';
      case BillCategory.cableTv:
        return '/bills/cable';
      case BillCategory.betting:
        return '/bills/betting';
      case BillCategory.rechargePins:
        return '/bills/recharge-pins';
      case BillCategory.airtimeToCash:
        return '/bills/airtime-to-cash';
      case BillCategory.water:
        return '/bills/water';
      case BillCategory.stablecoin:
        return '/bills/stablecoin';
      case BillCategory.virtualCard:
        return '/bills/virtual-card';
    }
  }

  bool get isComingSoon {
    return this == BillCategory.rechargePins ||
        this == BillCategory.airtimeToCash ||
        this == BillCategory.water ||
        this == BillCategory.stablecoin ||
        this == BillCategory.virtualCard;
  }

  bool get isAvailable => !isComingSoon;
}
