// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transaction_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PurchaseResultImpl _$$PurchaseResultImplFromJson(Map<String, dynamic> json) =>
    _$PurchaseResultImpl(
      success: json['success'] as bool,
      transactionId: json['transactionId'] as String,
      transactionRef: json['transactionRef'] as String?,
      providerRef: json['providerRef'] as String?,
      status: json['status'] as String,
      message: json['message'] as String,
      token: json['token'] as String?,
      units: json['units'] as String?,
      pointsEarned: (json['pointsEarned'] as num?)?.toInt(),
      errorMessage: json['errorMessage'] as String?,
    );

Map<String, dynamic> _$$PurchaseResultImplToJson(
  _$PurchaseResultImpl instance,
) => <String, dynamic>{
  'success': instance.success,
  'transactionId': instance.transactionId,
  'transactionRef': instance.transactionRef,
  'providerRef': instance.providerRef,
  'status': instance.status,
  'message': instance.message,
  'token': instance.token,
  'units': instance.units,
  'pointsEarned': instance.pointsEarned,
  'errorMessage': instance.errorMessage,
};
