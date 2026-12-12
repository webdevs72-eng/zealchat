// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'merchant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Merchant _$MerchantFromJson(Map<String, dynamic> json) => Merchant(
  id: json['id'] as String,
  businessName: json['business_name'] as String,
  businessDescription: json['business_description'] as String?,
  businessLogoUrl: json['business_logo_url'] as String?,
  businessBannerUrl: json['business_banner_url'] as String?,
  businessAddress: json['business_address'] as String?,
  businessEmail: json['business_email'] as String?,
  businessPhone: json['business_phone'] as String?,
  status: json['status'] == null
      ? MerchantStatus.draft
      : Merchant._statusFromJson(json['status'] as String),
  verificationDocuments: (json['verification_documents'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  isSponsored: json['is_sponsored'] as bool? ?? false,
  isFeatured: json['is_featured'] as bool? ?? false,
  categoryId: json['category_id'] as String?,
  operatingHours: json['operating_hours'] as Map<String, dynamic>?,
  isVacationMode: json['is_vacation_mode'] as bool? ?? false,
  vacationMessage: json['vacation_message'] as String?,
  deliveryLocations: json['delivery_locations'] as List<dynamic>?,
  rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
  totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
  submittedAt: json['submitted_at'] == null
      ? null
      : DateTime.parse(json['submitted_at'] as String),
  reviewedAt: json['reviewed_at'] == null
      ? null
      : DateTime.parse(json['reviewed_at'] as String),
  reviewedBy: json['reviewed_by'] as String?,
  rejectionReason: json['rejection_reason'] as String?,
  businessRegistration: json['business_registration'] as String?,
  taxId: json['tax_id'] as String?,
);

Map<String, dynamic> _$MerchantToJson(Merchant instance) => <String, dynamic>{
  'id': instance.id,
  'business_name': instance.businessName,
  'business_description': instance.businessDescription,
  'business_logo_url': instance.businessLogoUrl,
  'business_banner_url': instance.businessBannerUrl,
  'business_address': instance.businessAddress,
  'business_email': instance.businessEmail,
  'business_phone': instance.businessPhone,
  'status': Merchant._statusToJson(instance.status),
  'verification_documents': instance.verificationDocuments,
  'is_sponsored': instance.isSponsored,
  'is_featured': instance.isFeatured,
  'category_id': instance.categoryId,
  'operating_hours': instance.operatingHours,
  'is_vacation_mode': instance.isVacationMode,
  'vacation_message': instance.vacationMessage,
  'delivery_locations': instance.deliveryLocations,
  'rating': instance.rating,
  'total_reviews': instance.totalReviews,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
  'submitted_at': instance.submittedAt?.toIso8601String(),
  'reviewed_at': instance.reviewedAt?.toIso8601String(),
  'reviewed_by': instance.reviewedBy,
  'rejection_reason': instance.rejectionReason,
  'business_registration': instance.businessRegistration,
  'tax_id': instance.taxId,
};
