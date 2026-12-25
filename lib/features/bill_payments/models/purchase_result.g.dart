// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'purchase_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$BillPaymentSuccessImpl _$$BillPaymentSuccessImplFromJson(
  Map<String, dynamic> json,
) => _$BillPaymentSuccessImpl(
  transactionId: json['transactionId'] as String,
  message: json['message'] as String,
  transactionRef: json['transactionRef'] as String?,
  providerRef: json['providerRef'] as String?,
  token: json['token'] as String?,
  units: json['units'] as String?,
  pointsEarned: (json['pointsEarned'] as num?)?.toInt(),
  metadata: json['metadata'] as Map<String, dynamic>?,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$$BillPaymentSuccessImplToJson(
  _$BillPaymentSuccessImpl instance,
) => <String, dynamic>{
  'transactionId': instance.transactionId,
  'message': instance.message,
  'transactionRef': instance.transactionRef,
  'providerRef': instance.providerRef,
  'token': instance.token,
  'units': instance.units,
  'pointsEarned': instance.pointsEarned,
  'metadata': instance.metadata,
  'runtimeType': instance.$type,
};

_$BillPaymentPendingImpl _$$BillPaymentPendingImplFromJson(
  Map<String, dynamic> json,
) => _$BillPaymentPendingImpl(
  transactionId: json['transactionId'] as String,
  message: json['message'] as String,
  transactionRef: json['transactionRef'] as String?,
  providerRef: json['providerRef'] as String?,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$$BillPaymentPendingImplToJson(
  _$BillPaymentPendingImpl instance,
) => <String, dynamic>{
  'transactionId': instance.transactionId,
  'message': instance.message,
  'transactionRef': instance.transactionRef,
  'providerRef': instance.providerRef,
  'runtimeType': instance.$type,
};

_$BillPaymentFailedImpl _$$BillPaymentFailedImplFromJson(
  Map<String, dynamic> json,
) => _$BillPaymentFailedImpl(
  message: json['message'] as String,
  transactionId: json['transactionId'] as String?,
  errorCode: json['errorCode'] as String?,
  metadata: json['metadata'] as Map<String, dynamic>?,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$$BillPaymentFailedImplToJson(
  _$BillPaymentFailedImpl instance,
) => <String, dynamic>{
  'message': instance.message,
  'transactionId': instance.transactionId,
  'errorCode': instance.errorCode,
  'metadata': instance.metadata,
  'runtimeType': instance.$type,
};
