// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bill_payment_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MobileNetworkImpl _$$MobileNetworkImplFromJson(Map<String, dynamic> json) =>
    _$MobileNetworkImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      displayName: json['displayName'] as String,
      logoUrl: json['logoUrl'] as String?,
      color: json['color'] as String?,
    );

Map<String, dynamic> _$$MobileNetworkImplToJson(_$MobileNetworkImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'displayName': instance.displayName,
      'logoUrl': instance.logoUrl,
      'color': instance.color,
    };

_$CableProviderImpl _$$CableProviderImplFromJson(Map<String, dynamic> json) =>
    _$CableProviderImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      displayName: json['displayName'] as String,
      logoUrl: json['logoUrl'] as String?,
      color: json['color'] as String?,
    );

Map<String, dynamic> _$$CableProviderImplToJson(_$CableProviderImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'displayName': instance.displayName,
      'logoUrl': instance.logoUrl,
      'color': instance.color,
    };

_$ElectricityDiscoImpl _$$ElectricityDiscoImplFromJson(
  Map<String, dynamic> json,
) => _$ElectricityDiscoImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  displayName: json['displayName'] as String,
  logoUrl: json['logoUrl'] as String?,
  color: json['color'] as String?,
);

Map<String, dynamic> _$$ElectricityDiscoImplToJson(
  _$ElectricityDiscoImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'displayName': instance.displayName,
  'logoUrl': instance.logoUrl,
  'color': instance.color,
};

_$BettingProviderImpl _$$BettingProviderImplFromJson(
  Map<String, dynamic> json,
) => _$BettingProviderImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  displayName: json['displayName'] as String,
  logoUrl: json['logoUrl'] as String?,
  color: json['color'] as String?,
);

Map<String, dynamic> _$$BettingProviderImplToJson(
  _$BettingProviderImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'displayName': instance.displayName,
  'logoUrl': instance.logoUrl,
  'color': instance.color,
};

_$DataPlanImpl _$$DataPlanImplFromJson(Map<String, dynamic> json) =>
    _$DataPlanImpl(
      planId: json['planId'] as String,
      name: json['name'] as String,
      amount: (json['amount'] as num).toDouble(),
      validity: json['validity'] as String,
      dataAmount: json['dataAmount'] as String,
      network: json['network'] as String?,
    );

Map<String, dynamic> _$$DataPlanImplToJson(_$DataPlanImpl instance) =>
    <String, dynamic>{
      'planId': instance.planId,
      'name': instance.name,
      'amount': instance.amount,
      'validity': instance.validity,
      'dataAmount': instance.dataAmount,
      'network': instance.network,
    };

_$CablePackageImpl _$$CablePackageImplFromJson(Map<String, dynamic> json) =>
    _$CablePackageImpl(
      packageId: json['packageId'] as String,
      name: json['name'] as String,
      amount: (json['amount'] as num).toDouble(),
      validity: json['validity'] as String,
      provider: json['provider'] as String?,
    );

Map<String, dynamic> _$$CablePackageImplToJson(_$CablePackageImpl instance) =>
    <String, dynamic>{
      'packageId': instance.packageId,
      'name': instance.name,
      'amount': instance.amount,
      'validity': instance.validity,
      'provider': instance.provider,
    };

_$CustomerValidationImpl _$$CustomerValidationImplFromJson(
  Map<String, dynamic> json,
) => _$CustomerValidationImpl(
  isValid: json['isValid'] as bool,
  customerName: json['customerName'] as String?,
  customerAddress: json['customerAddress'] as String?,
  currentPlan: json['currentPlan'] as String?,
  meterType: json['meterType'] as String?,
  errorMessage: json['errorMessage'] as String?,
);

Map<String, dynamic> _$$CustomerValidationImplToJson(
  _$CustomerValidationImpl instance,
) => <String, dynamic>{
  'isValid': instance.isValid,
  'customerName': instance.customerName,
  'customerAddress': instance.customerAddress,
  'currentPlan': instance.currentPlan,
  'meterType': instance.meterType,
  'errorMessage': instance.errorMessage,
};

_$BillPaymentTransactionImpl _$$BillPaymentTransactionImplFromJson(
  Map<String, dynamic> json,
) => _$BillPaymentTransactionImpl(
  id: json['id'] as String,
  userId: json['userId'] as String,
  billType: json['billType'] as String,
  amount: (json['amount'] as num).toDouble(),
  status: json['status'] as String,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
  providerRef: json['providerRef'] as String?,
  token: json['token'] as String?,
  units: json['units'] as String?,
  message: json['message'] as String?,
  errorMessage: json['errorMessage'] as String?,
  phone: json['phone'] as String?,
  meterNumber: json['meterNumber'] as String?,
  smartcard: json['smartcard'] as String?,
  customerId: json['customerId'] as String?,
  metadata: json['metadata'] as Map<String, dynamic>?,
);

Map<String, dynamic> _$$BillPaymentTransactionImplToJson(
  _$BillPaymentTransactionImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'billType': instance.billType,
  'amount': instance.amount,
  'status': instance.status,
  'createdAt': instance.createdAt?.toIso8601String(),
  'completedAt': instance.completedAt?.toIso8601String(),
  'providerRef': instance.providerRef,
  'token': instance.token,
  'units': instance.units,
  'message': instance.message,
  'errorMessage': instance.errorMessage,
  'phone': instance.phone,
  'meterNumber': instance.meterNumber,
  'smartcard': instance.smartcard,
  'customerId': instance.customerId,
  'metadata': instance.metadata,
};
