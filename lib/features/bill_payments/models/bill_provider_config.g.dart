// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bill_provider_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PaymentApiConfigImpl _$$PaymentApiConfigImplFromJson(
  Map<String, dynamic> json,
) => _$PaymentApiConfigImpl(
  provider: json['provider'] as String,
  isEnabled: json['isEnabled'] as bool,
  isActive: json['isActive'] as bool,
  environment: json['environment'] as String,
  apiKey: json['apiKey'] as String,
  secretKey: json['secretKey'] as String?,
  publicKey: json['publicKey'] as String?,
  sandboxBaseUrl: json['sandboxBaseUrl'] as String,
  productionBaseUrl: json['productionBaseUrl'] as String,
  lastTested: json['lastTested'] == null
      ? null
      : DateTime.parse(json['lastTested'] as String),
  testPassed: json['testPassed'] as bool?,
  testMessage: json['testMessage'] as String?,
);

Map<String, dynamic> _$$PaymentApiConfigImplToJson(
  _$PaymentApiConfigImpl instance,
) => <String, dynamic>{
  'provider': instance.provider,
  'isEnabled': instance.isEnabled,
  'isActive': instance.isActive,
  'environment': instance.environment,
  'apiKey': instance.apiKey,
  'secretKey': instance.secretKey,
  'publicKey': instance.publicKey,
  'sandboxBaseUrl': instance.sandboxBaseUrl,
  'productionBaseUrl': instance.productionBaseUrl,
  'lastTested': instance.lastTested?.toIso8601String(),
  'testPassed': instance.testPassed,
  'testMessage': instance.testMessage,
};
