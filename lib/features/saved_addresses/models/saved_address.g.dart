// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_address.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SavedAddress _$SavedAddressFromJson(Map<String, dynamic> json) => SavedAddress(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  label:
      $enumDecodeNullable(_$AddressLabelEnumMap, json['label']) ??
      AddressLabel.other,
  fullName: json['full_name'] as String,
  phoneNumber: json['phone_number'] as String,
  addressLine1: json['address_line_1'] as String,
  addressLine2: json['address_line_2'] as String?,
  city: json['city'] as String,
  state: json['state'] as String,
  postalCode: json['postal_code'] as String?,
  country: json['country'] as String? ?? 'Nigeria',
  isDefault: json['is_default'] as bool? ?? false,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$SavedAddressToJson(SavedAddress instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'label': _$AddressLabelEnumMap[instance.label]!,
      'full_name': instance.fullName,
      'phone_number': instance.phoneNumber,
      'address_line_1': instance.addressLine1,
      'address_line_2': instance.addressLine2,
      'city': instance.city,
      'state': instance.state,
      'postal_code': instance.postalCode,
      'country': instance.country,
      'is_default': instance.isDefault,
      'created_at': instance.createdAt.toIso8601String(),
      'updated_at': instance.updatedAt.toIso8601String(),
    };

const _$AddressLabelEnumMap = {
  AddressLabel.home: 'home',
  AddressLabel.work: 'work',
  AddressLabel.other: 'other',
};
