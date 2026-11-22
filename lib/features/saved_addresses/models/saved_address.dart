import 'package:flutter/material.dart';
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'saved_address.g.dart';

enum AddressLabel {
  home,
  work,
  other,
}

extension AddressLabelExtension on AddressLabel {
  String toJson() {
    switch (this) {
      case AddressLabel.home:
        return 'home';
      case AddressLabel.work:
        return 'work';
      case AddressLabel.other:
        return 'other';
    }
  }

  IconData get icon {
    switch (this) {
      case AddressLabel.home:
        return Icons.home_outlined;
      case AddressLabel.work:
        return Icons.work_outline;
      case AddressLabel.other:
        return Icons.location_on_outlined;
    }
  }

  static AddressLabel fromJson(String json) {
    switch (json) {
      case 'home':
        return AddressLabel.home;
      case 'work':
        return AddressLabel.work;
      case 'other':
        return AddressLabel.other;
      default:
        return AddressLabel.other;
    }
  }
}

@JsonSerializable()
class SavedAddress {
  final String id;
  @JsonKey(name: 'user_id')
  final String userId;
  final AddressLabel label;
  @JsonKey(name: 'full_name')
  final String fullName;
  @JsonKey(name: 'phone_number')
  final String phoneNumber;
  @JsonKey(name: 'address_line_1')
  final String addressLine1;
  @JsonKey(name: 'address_line_2')
  final String? addressLine2;
  final String city;
  final String state;
  @JsonKey(name: 'postal_code')
  final String? postalCode;
  final String country;
  @JsonKey(name: 'is_default')
  final bool isDefault;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  SavedAddress({
    required this.id,
    required this.userId,
    this.label = AddressLabel.other,
    required this.fullName,
    required this.phoneNumber,
    required this.addressLine1,
    this.addressLine2,
    required this.city,
    required this.state,
    this.postalCode,
    this.country = 'Nigeria',
    this.isDefault = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    try {
      return _$SavedAddressFromJson(json);
    } catch (e) {
      return SavedAddress(
        id: json['id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        label: AddressLabelExtension.fromJson(json['label'] as String? ?? 'other'),
        fullName: json['full_name'] as String? ?? 'Unknown',
        phoneNumber: json['phone_number'] as String? ?? '',
        addressLine1: json['address_line_1'] as String? ?? '',
        addressLine2: json['address_line_2'] as String?,
        city: json['city'] as String? ?? '',
        state: json['state'] as String? ?? '',
        postalCode: json['postal_code'] as String?,
        country: json['country'] as String? ?? 'Nigeria',
        isDefault: json['is_default'] as bool? ?? false,
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$SavedAddressToJson(this);

  SavedAddress copyWith({
    String? id,
    String? userId,
    AddressLabel? label,
    String? fullName,
    String? phoneNumber,
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? state,
    String? postalCode,
    String? country,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      label: label ?? this.label,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      country: country ?? this.country,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
