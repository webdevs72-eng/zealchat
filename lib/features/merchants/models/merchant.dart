import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'merchant.g.dart';

enum MerchantStatus {
  draft,
  pending,
  pendingVerification,
  underReview,
  approved,
  suspended,
  rejected,
  archived,
}

extension MerchantStatusExtension on MerchantStatus {
  String toJson() {
    switch (this) {
      case MerchantStatus.draft:
        return 'draft';
      case MerchantStatus.pending:
        return 'pending';
      case MerchantStatus.pendingVerification:
        return 'pending_verification';
      case MerchantStatus.underReview:
        return 'under_review';
      case MerchantStatus.approved:
        return 'approved';
      case MerchantStatus.suspended:
        return 'suspended';
      case MerchantStatus.rejected:
        return 'rejected';
      case MerchantStatus.archived:
        return 'archived';
    }
  }

  static MerchantStatus fromJson(String json) {
    switch (json) {
      case 'draft':
        return MerchantStatus.draft;
      case 'pending':
        return MerchantStatus.pending;
      case 'pending_verification':
        return MerchantStatus.pendingVerification;
      case 'under_review':
        return MerchantStatus.underReview;
      case 'approved':
        return MerchantStatus.approved;
      case 'suspended':
        return MerchantStatus.suspended;
      case 'rejected':
        return MerchantStatus.rejected;
      case 'archived':
        return MerchantStatus.archived;
      default:
        return MerchantStatus.draft;
    }
  }
}

@JsonSerializable()
class Merchant {
  final String id;
  @JsonKey(name: 'business_name')
  final String businessName;
  @JsonKey(name: 'business_description')
  final String? businessDescription;
  @JsonKey(name: 'business_logo_url')
  final String? businessLogoUrl;
  @JsonKey(name: 'business_banner_url')
  final String? businessBannerUrl;
  @JsonKey(name: 'business_address')
  final String? businessAddress;
  @JsonKey(name: 'business_email')
  final String? businessEmail;
  @JsonKey(name: 'business_phone')
  final String? businessPhone;
  @JsonKey(name: 'status', fromJson: _statusFromJson, toJson: _statusToJson)
  final MerchantStatus status;
  @JsonKey(name: 'verification_documents')
  final List<String>? verificationDocuments;
  @JsonKey(name: 'is_sponsored')
  final bool isSponsored;
  @JsonKey(name: 'is_featured')
  final bool isFeatured;
  @JsonKey(name: 'category_id')
  final String? categoryId;
  @JsonKey(name: 'operating_hours')
  final Map<String, dynamic>? operatingHours;
  @JsonKey(name: 'is_vacation_mode')
  final bool isVacationMode;
  @JsonKey(name: 'vacation_message')
  final String? vacationMessage;
  @JsonKey(name: 'delivery_locations')
  final List<dynamic>? deliveryLocations;
  final double rating;
  @JsonKey(name: 'total_reviews')
  final int totalReviews;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;
  @JsonKey(name: 'submitted_at')
  final DateTime? submittedAt;
  @JsonKey(name: 'reviewed_at')
  final DateTime? reviewedAt;
  @JsonKey(name: 'reviewed_by')
  final String? reviewedBy;
  @JsonKey(name: 'rejection_reason')
  final String? rejectionReason;
  @JsonKey(name: 'business_registration')
  final String? businessRegistration;
  @JsonKey(name: 'tax_id')
  final String? taxId;

  Merchant({
    required this.id,
    required this.businessName,
    this.businessDescription,
    this.businessLogoUrl,
    this.businessBannerUrl,
    this.businessAddress,
    this.businessEmail,
    this.businessPhone,
    this.status = MerchantStatus.draft,
    this.verificationDocuments,
    this.isSponsored = false,
    this.isFeatured = false,
    this.categoryId,
    this.operatingHours,
    this.isVacationMode = false,
    this.vacationMessage,
    this.deliveryLocations,
    this.rating = 0.0,
    this.totalReviews = 0,
    required this.createdAt,
    required this.updatedAt,
    this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
    this.businessRegistration,
    this.taxId,
  });

  factory Merchant.fromJson(Map<String, dynamic> json) {
    try {
      return _$MerchantFromJson(json);
    } catch (e) {
      // Handle null/missing required fields with defaults
      return Merchant(
        id: json['id'] as String? ?? '',
        businessName:
            json['business_name'] as String? ??
            json['store_name'] as String? ??
            'Unknown',
        businessDescription:
            json['business_description'] as String? ??
            json['store_description'] as String?,
        businessLogoUrl:
            json['business_logo_url'] as String? ??
            json['store_logo_url'] as String?,
        businessBannerUrl: json['business_banner_url'] as String?,
        businessAddress: json['business_address'] as String?,
        businessEmail: json['business_email'] as String?,
        businessPhone: json['business_phone'] as String?,
        status: _statusFromJson(
          json['approval_status'] as String? ??
              json['status'] as String? ??
              'draft',
        ),
        verificationDocuments:
            (json['verification_documents'] as List<dynamic>?)?.cast<String>(),
        isSponsored: json['is_sponsored'] as bool? ?? false,
        isFeatured: json['is_featured'] as bool? ?? false,
        categoryId: json['category_id'] as String?,
        operatingHours: json['operating_hours'] as Map<String, dynamic>?,
        isVacationMode: json['is_vacation_mode'] as bool? ?? false,
        vacationMessage: json['vacation_message'] as String?,
        deliveryLocations: json['delivery_locations'] as List<dynamic>?,
        rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
        totalReviews: json['total_reviews'] as int? ?? 0,
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(
          json['created_at'],
        ),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(
          json['updated_at'],
        ),
        submittedAt: FirestoreTimestampConverter.toDateTime(
          json['submitted_at'],
        ),
        reviewedAt: FirestoreTimestampConverter.toDateTime(json['reviewed_at']),
        reviewedBy: json['reviewed_by'] as String?,
        rejectionReason: json['rejection_reason'] as String?,
        businessRegistration: json['business_registration'] as String?,
        taxId: json['tax_id'] as String?,
      );
    }
  }

  Map<String, dynamic> toJson() => _$MerchantToJson(this);

  static MerchantStatus _statusFromJson(String json) =>
      MerchantStatusExtension.fromJson(json);

  static String _statusToJson(MerchantStatus status) => status.toJson();
}
