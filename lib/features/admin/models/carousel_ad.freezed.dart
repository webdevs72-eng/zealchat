// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'carousel_ad.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CarouselAd _$CarouselAdFromJson(Map<String, dynamic> json) {
  return _CarouselAd.fromJson(json);
}

/// @nodoc
mixin _$CarouselAd {
  String get id => throw _privateConstructorUsedError;
  String get imageUrl => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String? get promoText => throw _privateConstructorUsedError;
  String? get actionUrl => throw _privateConstructorUsedError;
  String? get actionType =>
      throw _privateConstructorUsedError; // 'url', 'screen', 'product', 'bill'
  bool get isActive => throw _privateConstructorUsedError;
  int get displayOrder => throw _privateConstructorUsedError;
  int get impressionCount => throw _privateConstructorUsedError;
  int get clickCount => throw _privateConstructorUsedError;
  DateTime? get startDate => throw _privateConstructorUsedError;
  DateTime? get endDate => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this CarouselAd to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CarouselAd
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CarouselAdCopyWith<CarouselAd> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CarouselAdCopyWith<$Res> {
  factory $CarouselAdCopyWith(
    CarouselAd value,
    $Res Function(CarouselAd) then,
  ) = _$CarouselAdCopyWithImpl<$Res, CarouselAd>;
  @useResult
  $Res call({
    String id,
    String imageUrl,
    String title,
    String? description,
    String? promoText,
    String? actionUrl,
    String? actionType,
    bool isActive,
    int displayOrder,
    int impressionCount,
    int clickCount,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$CarouselAdCopyWithImpl<$Res, $Val extends CarouselAd>
    implements $CarouselAdCopyWith<$Res> {
  _$CarouselAdCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CarouselAd
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? imageUrl = null,
    Object? title = null,
    Object? description = freezed,
    Object? promoText = freezed,
    Object? actionUrl = freezed,
    Object? actionType = freezed,
    Object? isActive = null,
    Object? displayOrder = null,
    Object? impressionCount = null,
    Object? clickCount = null,
    Object? startDate = freezed,
    Object? endDate = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            imageUrl: null == imageUrl
                ? _value.imageUrl
                : imageUrl // ignore: cast_nullable_to_non_nullable
                      as String,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            promoText: freezed == promoText
                ? _value.promoText
                : promoText // ignore: cast_nullable_to_non_nullable
                      as String?,
            actionUrl: freezed == actionUrl
                ? _value.actionUrl
                : actionUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            actionType: freezed == actionType
                ? _value.actionType
                : actionType // ignore: cast_nullable_to_non_nullable
                      as String?,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            displayOrder: null == displayOrder
                ? _value.displayOrder
                : displayOrder // ignore: cast_nullable_to_non_nullable
                      as int,
            impressionCount: null == impressionCount
                ? _value.impressionCount
                : impressionCount // ignore: cast_nullable_to_non_nullable
                      as int,
            clickCount: null == clickCount
                ? _value.clickCount
                : clickCount // ignore: cast_nullable_to_non_nullable
                      as int,
            startDate: freezed == startDate
                ? _value.startDate
                : startDate // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            endDate: freezed == endDate
                ? _value.endDate
                : endDate // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CarouselAdImplCopyWith<$Res>
    implements $CarouselAdCopyWith<$Res> {
  factory _$$CarouselAdImplCopyWith(
    _$CarouselAdImpl value,
    $Res Function(_$CarouselAdImpl) then,
  ) = __$$CarouselAdImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String imageUrl,
    String title,
    String? description,
    String? promoText,
    String? actionUrl,
    String? actionType,
    bool isActive,
    int displayOrder,
    int impressionCount,
    int clickCount,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$CarouselAdImplCopyWithImpl<$Res>
    extends _$CarouselAdCopyWithImpl<$Res, _$CarouselAdImpl>
    implements _$$CarouselAdImplCopyWith<$Res> {
  __$$CarouselAdImplCopyWithImpl(
    _$CarouselAdImpl _value,
    $Res Function(_$CarouselAdImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CarouselAd
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? imageUrl = null,
    Object? title = null,
    Object? description = freezed,
    Object? promoText = freezed,
    Object? actionUrl = freezed,
    Object? actionType = freezed,
    Object? isActive = null,
    Object? displayOrder = null,
    Object? impressionCount = null,
    Object? clickCount = null,
    Object? startDate = freezed,
    Object? endDate = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$CarouselAdImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        imageUrl: null == imageUrl
            ? _value.imageUrl
            : imageUrl // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        promoText: freezed == promoText
            ? _value.promoText
            : promoText // ignore: cast_nullable_to_non_nullable
                  as String?,
        actionUrl: freezed == actionUrl
            ? _value.actionUrl
            : actionUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        actionType: freezed == actionType
            ? _value.actionType
            : actionType // ignore: cast_nullable_to_non_nullable
                  as String?,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        displayOrder: null == displayOrder
            ? _value.displayOrder
            : displayOrder // ignore: cast_nullable_to_non_nullable
                  as int,
        impressionCount: null == impressionCount
            ? _value.impressionCount
            : impressionCount // ignore: cast_nullable_to_non_nullable
                  as int,
        clickCount: null == clickCount
            ? _value.clickCount
            : clickCount // ignore: cast_nullable_to_non_nullable
                  as int,
        startDate: freezed == startDate
            ? _value.startDate
            : startDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        endDate: freezed == endDate
            ? _value.endDate
            : endDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CarouselAdImpl implements _CarouselAd {
  const _$CarouselAdImpl({
    required this.id,
    required this.imageUrl,
    required this.title,
    this.description,
    this.promoText,
    this.actionUrl,
    this.actionType,
    this.isActive = true,
    this.displayOrder = 0,
    this.impressionCount = 0,
    this.clickCount = 0,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.updatedAt,
  });

  factory _$CarouselAdImpl.fromJson(Map<String, dynamic> json) =>
      _$$CarouselAdImplFromJson(json);

  @override
  final String id;
  @override
  final String imageUrl;
  @override
  final String title;
  @override
  final String? description;
  @override
  final String? promoText;
  @override
  final String? actionUrl;
  @override
  final String? actionType;
  // 'url', 'screen', 'product', 'bill'
  @override
  @JsonKey()
  final bool isActive;
  @override
  @JsonKey()
  final int displayOrder;
  @override
  @JsonKey()
  final int impressionCount;
  @override
  @JsonKey()
  final int clickCount;
  @override
  final DateTime? startDate;
  @override
  final DateTime? endDate;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'CarouselAd(id: $id, imageUrl: $imageUrl, title: $title, description: $description, promoText: $promoText, actionUrl: $actionUrl, actionType: $actionType, isActive: $isActive, displayOrder: $displayOrder, impressionCount: $impressionCount, clickCount: $clickCount, startDate: $startDate, endDate: $endDate, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CarouselAdImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.promoText, promoText) ||
                other.promoText == promoText) &&
            (identical(other.actionUrl, actionUrl) ||
                other.actionUrl == actionUrl) &&
            (identical(other.actionType, actionType) ||
                other.actionType == actionType) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.displayOrder, displayOrder) ||
                other.displayOrder == displayOrder) &&
            (identical(other.impressionCount, impressionCount) ||
                other.impressionCount == impressionCount) &&
            (identical(other.clickCount, clickCount) ||
                other.clickCount == clickCount) &&
            (identical(other.startDate, startDate) ||
                other.startDate == startDate) &&
            (identical(other.endDate, endDate) || other.endDate == endDate) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    imageUrl,
    title,
    description,
    promoText,
    actionUrl,
    actionType,
    isActive,
    displayOrder,
    impressionCount,
    clickCount,
    startDate,
    endDate,
    createdAt,
    updatedAt,
  );

  /// Create a copy of CarouselAd
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CarouselAdImplCopyWith<_$CarouselAdImpl> get copyWith =>
      __$$CarouselAdImplCopyWithImpl<_$CarouselAdImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CarouselAdImplToJson(this);
  }
}

abstract class _CarouselAd implements CarouselAd {
  const factory _CarouselAd({
    required final String id,
    required final String imageUrl,
    required final String title,
    final String? description,
    final String? promoText,
    final String? actionUrl,
    final String? actionType,
    final bool isActive,
    final int displayOrder,
    final int impressionCount,
    final int clickCount,
    final DateTime? startDate,
    final DateTime? endDate,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$CarouselAdImpl;

  factory _CarouselAd.fromJson(Map<String, dynamic> json) =
      _$CarouselAdImpl.fromJson;

  @override
  String get id;
  @override
  String get imageUrl;
  @override
  String get title;
  @override
  String? get description;
  @override
  String? get promoText;
  @override
  String? get actionUrl;
  @override
  String? get actionType; // 'url', 'screen', 'product', 'bill'
  @override
  bool get isActive;
  @override
  int get displayOrder;
  @override
  int get impressionCount;
  @override
  int get clickCount;
  @override
  DateTime? get startDate;
  @override
  DateTime? get endDate;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of CarouselAd
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CarouselAdImplCopyWith<_$CarouselAdImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
