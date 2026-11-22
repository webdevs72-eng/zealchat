// Bill Payment Models for StroWallet Integration
// Matches Cloud Functions TypeScript types

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
export 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

// ============================================================================
// ENUMS
// ============================================================================

enum BillCategory {
  airtime,
  data,
  cable,
  electricity,
  rechargeCard;

  String get displayName {
    switch (this) {
      case BillCategory.airtime:
        return 'Airtime Top-up';
      case BillCategory.data:
        return 'Data Bundles';
      case BillCategory.cable:
        return 'Cable TV';
      case BillCategory.electricity:
        return 'Electricity';
      case BillCategory.rechargeCard:
        return 'Recharge Card';
    }
  }

  String get id => name;
}

enum MobileNetwork {
  mtn,
  airtel,
  glo,
  nineMobile,
  nmobile;

  String get displayName {
    switch (this) {
      case MobileNetwork.mtn:
        return 'MTN';
      case MobileNetwork.airtel:
        return 'Airtel';
      case MobileNetwork.glo:
        return 'Glo';
      case MobileNetwork.nineMobile:
        return '9Mobile';
      case MobileNetwork.nmobile:
        return '9Mobile';
    }
  }

  String get id => name == 'nineMobile' || name == 'nmobile' ? '9mobile' : name;

  String get serviceId {
    switch (this) {
      case MobileNetwork.mtn:
        return 'mtn-airtime';
      case MobileNetwork.airtel:
        return 'airtel-airtime';
      case MobileNetwork.glo:
        return 'glo-airtime';
      case MobileNetwork.nineMobile:
      case MobileNetwork.nmobile:
        return 'etisalat-airtime';
    }
  }

  static MobileNetwork? fromString(String value) {
    try {
      if (value == '9mobile') return MobileNetwork.nineMobile;
      if (value == 'nmobile') return MobileNetwork.nmobile;
      return MobileNetwork.values.firstWhere((e) => e.name == value);
    } catch (e) {
      return null;
    }
  }
}

enum DataServiceId {
  mtnData,
  airtelData,
  gloData,
  etisalatData,
  spectranet,
  smileDirect;

  String get displayName {
    switch (this) {
      case DataServiceId.mtnData:
        return 'MTN Data';
      case DataServiceId.airtelData:
        return 'Airtel Data';
      case DataServiceId.gloData:
        return 'Glo Data';
      case DataServiceId.etisalatData:
        return '9Mobile Data';
      case DataServiceId.spectranet:
        return 'Spectranet';
      case DataServiceId.smileDirect:
        return 'Smile';
    }
  }

  String get apiId {
    switch (this) {
      case DataServiceId.mtnData:
        return 'mtn-data';
      case DataServiceId.airtelData:
        return 'airtel-data';
      case DataServiceId.gloData:
        return 'glo-data';
      case DataServiceId.etisalatData:
        return 'etisalat-data';
      case DataServiceId.spectranet:
        return 'spectranet';
      case DataServiceId.smileDirect:
        return 'smile-direct';
    }
  }

  static DataServiceId? fromString(String value) {
    try {
      // Handle API format (mtn-data)
      if (value.contains('-')) {
        return DataServiceId.values.firstWhere((e) => e.apiId == value);
      }
      return DataServiceId.values.firstWhere((e) => e.name == value);
    } catch (e) {
      return null;
    }
  }
}

enum CableTVProvider {
  dstv,
  gotv,
  startimes,
  showmax;

  String get displayName {
    switch (this) {
      case CableTVProvider.dstv:
        return 'DStv';
      case CableTVProvider.gotv:
        return 'GOtv';
      case CableTVProvider.startimes:
        return 'StarTimes';
      case CableTVProvider.showmax:
        return 'Showmax';
    }
  }

  String get id => name;

  String get serviceId {
    switch (this) {
      case CableTVProvider.dstv:
        return 'dstv-subscription';
      case CableTVProvider.gotv:
        return 'gotv-subscription';
      case CableTVProvider.startimes:
        return 'startimes-subscription';
      case CableTVProvider.showmax:
        return 'showmax-subscription';
    }
  }

  static CableTVProvider? fromString(String value) {
    try {
      return CableTVProvider.values.firstWhere((e) => e.name == value);
    } catch (e) {
      return null;
    }
  }
}

enum ElectricityProvider {
  ikejaElectric,
  ekoElectric,
  kanoElectric,
  portharcourtElectric,
  josElectric,
  kadunaElectric,
  abujaElectric,
  ibadanElectric,
  enuguElectric,
  beninElectric,
  abaElectric,
  yolaElectric;

  String get displayName {
    final name = this.name.replaceAll('Electric', ' Electric');
    if (name.isEmpty) return '';
    return name[0].toUpperCase() + name.substring(1).replaceAllMapped(
          RegExp(r'([A-Z])'),
          (match) => ' ${match.group(0)}',
        );
  }

  String get apiId => name.replaceAllMapped(
        RegExp(r'([A-Z])'),
        (match) => '-${match.group(0)!.toLowerCase()}',
      );

  String get serviceId => apiId;

  static ElectricityProvider? fromString(String value) {
    try {
      return ElectricityProvider.values.firstWhere((e) => e.apiId == value);
    } catch (e) {
      return null;
    }
  }
}

enum MeterType {
  prepaid,
  postpaid;

  String get displayName {
    if (name.isEmpty) return '';
    return name[0].toUpperCase() + name.substring(1);
  }
  String get id => name;

  static MeterType? fromString(String value) {
    try {
      return MeterType.values.firstWhere((e) => e.name == value);
    } catch (e) {
      return null;
    }
  }
}

enum TransactionStatus {
  pending,
  processing,
  completed,
  failed,
  refunded,
  timeout;

  String get displayName {
    switch (this) {
      case TransactionStatus.pending:
        return 'Pending';
      case TransactionStatus.processing:
        return 'Processing';
      case TransactionStatus.completed:
        return 'Completed';
      case TransactionStatus.failed:
        return 'Failed';
      case TransactionStatus.refunded:
        return 'Refunded';
      case TransactionStatus.timeout:
        return 'Timeout';
    }
  }

  bool get isSuccess => this == TransactionStatus.completed;
  bool get isProcessing =>
      this == TransactionStatus.pending || this == TransactionStatus.processing;
  bool get isFailure =>
      this == TransactionStatus.failed ||
      this == TransactionStatus.refunded ||
      this == TransactionStatus.timeout;

  static TransactionStatus? fromString(String value) {
    try {
      return TransactionStatus.values.firstWhere((e) => e.name == value);
    } catch (e) {
      return null;
    }
  }
}

enum ProfitMode {
  percentage,
  fixed,
  hybrid;

  static ProfitMode? fromString(String value) {
    try {
      return ProfitMode.values.firstWhere((e) => e.name == value);
    } catch (e) {
      return null;
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

class BillCategoryInfo {
  final String id;
  final String name;
  final String? iconUrl;
  final bool enabled;
  final int sortOrder;
  final List<String>? networks;
  final List<String>? providers;
  final bool isActive;
  final String? displayName;

  const BillCategoryInfo({
    required this.id,
    required this.name,
    this.iconUrl,
    required this.enabled,
    required this.sortOrder,
    this.networks,
    this.providers,
    this.isActive = true,
    this.displayName,
  });

  factory BillCategoryInfo.fromJson(Map<String, dynamic> json) {
    return BillCategoryInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      iconUrl: json['icon_url'] as String?,
      enabled: json['enabled'] as bool? ?? true,
      sortOrder: json['sort_order'] as int? ?? 0,
      networks: (json['networks'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      providers: (json['providers'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      isActive: json['is_active'] as bool? ?? true,
      displayName: json['display_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon_url': iconUrl,
      'enabled': enabled,
      'sort_order': sortOrder,
      'networks': networks,
      'providers': providers,
      'is_active': isActive,
      'display_name': displayName,
    };
  }

  BillCategory? get category => BillCategory.values
      .cast<BillCategory?>()
      .firstWhere((e) => e?.name == id, orElse: () => null);
}

class BillProduct {
  final String id;
  final BillCategory category;
  final String provider;
  final String name;
  final String variationCode;
  final double amount;
  final String? validity;
  final String? description;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? serviceId;

  const BillProduct({
    required this.id,
    required this.category,
    required this.provider,
    required this.name,
    required this.variationCode,
    required this.amount,
    this.validity,
    this.description,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
    this.serviceId,
  });

  factory BillProduct.fromJson(Map<String, dynamic> json) {
    return BillProduct(
      id: json['id'] as String,
      category: BillCategory.values.firstWhere(
        (e) => e.name == json['category'],
      ),
      provider: json['provider'] as String,
      name: json['name'] as String,
      variationCode: json['variation_code'] as String,
      amount: (json['amount'] as num).toDouble(),
      validity: json['validity'] as String?,
      description: json['description'] as String?,
      enabled: json['enabled'] as bool? ?? true,
      createdAt: (json['created_at'] as firestore.Timestamp).toDate(),
      updatedAt: (json['updated_at'] as firestore.Timestamp).toDate(),
      serviceId: json['service_id'] as String? ?? json['provider'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.name,
      'provider': provider,
      'name': name,
      'variation_code': variationCode,
      'amount': amount,
      'validity': validity,
      'description': description,
      'enabled': enabled,
      'created_at': firestore.Timestamp.fromDate(createdAt),
      'updated_at': firestore.Timestamp.fromDate(updatedAt),
      'service_id': serviceId,
    };
  }
}

class BillPaymentTransaction {
  final String id;
  final String userId;
  final BillCategory category;
  final String provider;
  final String recipient;
  final double amount;
  final double profit;
  final double totalCharged;
  final String? variationCode;
  final TransactionStatus status;
  final String? strowalletReference;
  final String? token; // For electricity
  final String? errorMessage;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  const BillPaymentTransaction({
    required this.id,
    required this.userId,
    required this.category,
    required this.provider,
    required this.recipient,
    required this.amount,
    required this.profit,
    required this.totalCharged,
    this.variationCode,
    required this.status,
    this.strowalletReference,
    this.token,
    this.errorMessage,
    required this.metadata,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  factory BillPaymentTransaction.fromJson(Map<String, dynamic> json) {
    return BillPaymentTransaction(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      category: BillCategory.values.firstWhere(
        (e) => e.name == json['category'],
      ),
      provider: json['provider'] as String,
      recipient: json['recipient'] as String,
      amount: (json['amount'] as num).toDouble(),
      profit: (json['profit'] as num).toDouble(),
      totalCharged: (json['total_charged'] as num).toDouble(),
      variationCode: json['variation_code'] as String?,
      status: TransactionStatus.fromString(json['status'] as String) ??
          TransactionStatus.pending,
      strowalletReference: json['strowallet_reference'] as String?,
      token: json['token'] as String?,
      errorMessage: json['error_message'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: (json['created_at'] as firestore.Timestamp).toDate(),
      updatedAt: (json['updated_at'] as firestore.Timestamp).toDate(),
      completedAt: json['completed_at'] != null
          ? (json['completed_at'] as firestore.Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'category': category.name,
      'provider': provider,
      'recipient': recipient,
      'amount': amount,
      'profit': profit,
      'total_charged': totalCharged,
      'variation_code': variationCode,
      'status': status.name,
      'strowallet_reference': strowalletReference,
      'token': token,
      'error_message': errorMessage,
      'metadata': metadata,
      'created_at': firestore.Timestamp.fromDate(createdAt),
      'updated_at': firestore.Timestamp.fromDate(updatedAt),
      'completed_at':
          completedAt != null ? firestore.Timestamp.fromDate(completedAt!) : null,
    };
  }

  String get displayTitle {
    switch (category) {
      case BillCategory.airtime:
        return '$provider Airtime';
      case BillCategory.data:
        return metadata['plan_name'] ?? '$provider Data';
      case BillCategory.cable:
        return metadata['plan_name'] ?? '$provider Subscription';
      case BillCategory.electricity:
        return '$provider Token';
      case BillCategory.rechargeCard:
        return 'Recharge Cards (${metadata['quantity'] ?? 1}x)';
    }
  }

  String get formattedAmount => '₦${amount.toStringAsFixed(2)}';
  String get formattedProfit => '₦${profit.toStringAsFixed(2)}';
  String get formattedTotal => '₦${totalCharged.toStringAsFixed(2)}';
  
  /// Alias for profit
  double get profitEarned => profit;
  
  /// Reference number alias
  String get referenceNumber => strowalletReference ?? id;
  
  /// Product name from metadata or provider
  String get productName => metadata['plan_name'] ?? metadata['product_name'] ?? provider;
  
  /// Provider reference (strowalletReference)
  String? get providerReference => strowalletReference;
}

class CustomerValidationResult {
  final bool success;
  final bool? isValid;
  final String? customerName;
  final Map<String, dynamic>? customerDetails;
  final String? error;
  final String? currentBouquet;
  final String? dueDate;
  final String? address;

  const CustomerValidationResult({
    required this.success,
    this.isValid,
    this.customerName,
    this.customerDetails,
    this.error,
    this.currentBouquet,
    this.dueDate,
    this.address,
  });

  factory CustomerValidationResult.fromJson(Map<String, dynamic> json) {
    return CustomerValidationResult(
      success: json['success'] as bool,
      isValid: json['is_valid'] as bool?,
      customerName: json['customer_name'] as String?,
      customerDetails: json['customer_details'] as Map<String, dynamic>?,
      error: json['error'] as String?,
      currentBouquet: json['current_bouquet'] as String?,
      dueDate: json['due_date'] as String?,
      address: json['address'] as String?,
    );
  }

  bool get isValidated => success && (isValid ?? false);
}

class PurchaseResult {
  final bool success;
  final String? transactionId;
  final String? reference;
  final String? token;
  final TransactionStatus? status;
  final double? newBalance;
  final String? planName;
  final String? error;

  const PurchaseResult({
    required this.success,
    this.transactionId,
    this.reference,
    this.token,
    this.status,
    this.newBalance,
    this.planName,
    this.error,
  });

  factory PurchaseResult.fromJson(Map<String, dynamic> json) {
    return PurchaseResult(
      success: json['success'] as bool,
      transactionId: json['transaction_id'] as String?,
      reference: json['reference'] as String?,
      token: json['token'] as String?,
      status: json['status'] != null
          ? TransactionStatus.fromString(json['status'] as String)
          : null,
      newBalance: json['new_balance'] != null
          ? (json['new_balance'] as num).toDouble()
          : null,
      planName: json['plan_name'] as String?,
      error: json['error'] as String?,
    );
  }
}

class SavedBeneficiary {
  final String id;
  final String userId;
  final BillCategory category;
  final String provider;
  final String recipient;
  final String label; // e.g., "Mom's MTN", "Home DSTV"
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final String? serviceId;
  final String? accountNumber;
  final String? accountName;
  final String? nickname;

  const SavedBeneficiary({
    required this.id,
    required this.userId,
    required this.category,
    required this.provider,
    required this.recipient,
    required this.label,
    this.metadata,
    required this.createdAt,
    required this.lastUsedAt,
    this.serviceId,
    this.accountNumber,
    this.accountName,
    this.nickname,
  });

  factory SavedBeneficiary.fromJson(Map<String, dynamic> json) {
    return SavedBeneficiary(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      category: BillCategory.values.firstWhere(
        (e) => e.name == json['category'],
      ),
      provider: json['provider'] as String,
      recipient: json['recipient'] as String,
      label: json['label'] as String,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: (json['created_at'] as firestore.Timestamp).toDate(),
      lastUsedAt: (json['last_used_at'] as firestore.Timestamp).toDate(),
      serviceId: json['service_id'] as String?,
      accountNumber: json['account_number'] as String?,
      accountName: json['account_name'] as String?,
      nickname: json['nickname'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'category': category.name,
      'provider': provider,
      'recipient': recipient,
      'label': label,
      'metadata': metadata,
      'created_at': firestore.Timestamp.fromDate(createdAt),
      'last_used_at': firestore.Timestamp.fromDate(lastUsedAt),
      'service_id': serviceId,
      'account_number': accountNumber,
      'account_name': accountName,
      'nickname': nickname,
    };
  }
}

class TransactionReceipt {
  final BillPaymentTransaction transaction;
  final String? customerName;

  const TransactionReceipt({
    required this.transaction,
    this.customerName,
  });

  String get formattedDate {
    final date = transaction.completedAt ?? transaction.createdAt;
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String get statusMessage {
    switch (transaction.status) {
      case TransactionStatus.completed:
        return 'Transaction Successful';
      case TransactionStatus.processing:
        return 'Processing...';
      case TransactionStatus.failed:
        return 'Transaction Failed';
      case TransactionStatus.refunded:
        return 'Transaction Refunded';
      default:
        return 'Pending';
    }
  }
}
