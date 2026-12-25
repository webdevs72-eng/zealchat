// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'purchase_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

BillPaymentResult _$BillPaymentResultFromJson(Map<String, dynamic> json) {
  switch (json['runtimeType']) {
    case 'success':
      return BillPaymentSuccess.fromJson(json);
    case 'pending':
      return BillPaymentPending.fromJson(json);
    case 'failed':
      return BillPaymentFailed.fromJson(json);

    default:
      throw CheckedFromJsonException(
        json,
        'runtimeType',
        'BillPaymentResult',
        'Invalid union type "${json['runtimeType']}"!',
      );
  }
}

/// @nodoc
mixin _$BillPaymentResult {
  String? get transactionId => throw _privateConstructorUsedError;
  String get message => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )
    success,
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )
    pending,
    required TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )
    failed,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult? Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
    required TResult orElse(),
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(BillPaymentSuccess value) success,
    required TResult Function(BillPaymentPending value) pending,
    required TResult Function(BillPaymentFailed value) failed,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(BillPaymentSuccess value)? success,
    TResult? Function(BillPaymentPending value)? pending,
    TResult? Function(BillPaymentFailed value)? failed,
  }) => throw _privateConstructorUsedError;
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(BillPaymentSuccess value)? success,
    TResult Function(BillPaymentPending value)? pending,
    TResult Function(BillPaymentFailed value)? failed,
    required TResult orElse(),
  }) => throw _privateConstructorUsedError;

  /// Serializes this BillPaymentResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BillPaymentResultCopyWith<BillPaymentResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BillPaymentResultCopyWith<$Res> {
  factory $BillPaymentResultCopyWith(
    BillPaymentResult value,
    $Res Function(BillPaymentResult) then,
  ) = _$BillPaymentResultCopyWithImpl<$Res, BillPaymentResult>;
  @useResult
  $Res call({String transactionId, String message});
}

/// @nodoc
class _$BillPaymentResultCopyWithImpl<$Res, $Val extends BillPaymentResult>
    implements $BillPaymentResultCopyWith<$Res> {
  _$BillPaymentResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? transactionId = null, Object? message = null}) {
    return _then(
      _value.copyWith(
            transactionId: null == transactionId
                ? _value.transactionId!
                : transactionId // ignore: cast_nullable_to_non_nullable
                      as String,
            message: null == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$BillPaymentSuccessImplCopyWith<$Res>
    implements $BillPaymentResultCopyWith<$Res> {
  factory _$$BillPaymentSuccessImplCopyWith(
    _$BillPaymentSuccessImpl value,
    $Res Function(_$BillPaymentSuccessImpl) then,
  ) = __$$BillPaymentSuccessImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String transactionId,
    String message,
    String? transactionRef,
    String? providerRef,
    String? token,
    String? units,
    int? pointsEarned,
    Map<String, dynamic>? metadata,
  });
}

/// @nodoc
class __$$BillPaymentSuccessImplCopyWithImpl<$Res>
    extends _$BillPaymentResultCopyWithImpl<$Res, _$BillPaymentSuccessImpl>
    implements _$$BillPaymentSuccessImplCopyWith<$Res> {
  __$$BillPaymentSuccessImplCopyWithImpl(
    _$BillPaymentSuccessImpl _value,
    $Res Function(_$BillPaymentSuccessImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? transactionId = null,
    Object? message = null,
    Object? transactionRef = freezed,
    Object? providerRef = freezed,
    Object? token = freezed,
    Object? units = freezed,
    Object? pointsEarned = freezed,
    Object? metadata = freezed,
  }) {
    return _then(
      _$BillPaymentSuccessImpl(
        transactionId: null == transactionId
            ? _value.transactionId
            : transactionId // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        transactionRef: freezed == transactionRef
            ? _value.transactionRef
            : transactionRef // ignore: cast_nullable_to_non_nullable
                  as String?,
        providerRef: freezed == providerRef
            ? _value.providerRef
            : providerRef // ignore: cast_nullable_to_non_nullable
                  as String?,
        token: freezed == token
            ? _value.token
            : token // ignore: cast_nullable_to_non_nullable
                  as String?,
        units: freezed == units
            ? _value.units
            : units // ignore: cast_nullable_to_non_nullable
                  as String?,
        pointsEarned: freezed == pointsEarned
            ? _value.pointsEarned
            : pointsEarned // ignore: cast_nullable_to_non_nullable
                  as int?,
        metadata: freezed == metadata
            ? _value._metadata
            : metadata // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$BillPaymentSuccessImpl implements BillPaymentSuccess {
  const _$BillPaymentSuccessImpl({
    required this.transactionId,
    required this.message,
    this.transactionRef,
    this.providerRef,
    this.token,
    this.units,
    this.pointsEarned,
    final Map<String, dynamic>? metadata,
    final String? $type,
  }) : _metadata = metadata,
       $type = $type ?? 'success';

  factory _$BillPaymentSuccessImpl.fromJson(Map<String, dynamic> json) =>
      _$$BillPaymentSuccessImplFromJson(json);

  @override
  final String transactionId;
  @override
  final String message;
  @override
  final String? transactionRef;
  @override
  final String? providerRef;
  @override
  final String? token;
  @override
  final String? units;
  @override
  final int? pointsEarned;
  final Map<String, dynamic>? _metadata;
  @override
  Map<String, dynamic>? get metadata {
    final value = _metadata;
    if (value == null) return null;
    if (_metadata is EqualUnmodifiableMapView) return _metadata;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @JsonKey(name: 'runtimeType')
  final String $type;

  @override
  String toString() {
    return 'BillPaymentResult.success(transactionId: $transactionId, message: $message, transactionRef: $transactionRef, providerRef: $providerRef, token: $token, units: $units, pointsEarned: $pointsEarned, metadata: $metadata)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BillPaymentSuccessImpl &&
            (identical(other.transactionId, transactionId) ||
                other.transactionId == transactionId) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.transactionRef, transactionRef) ||
                other.transactionRef == transactionRef) &&
            (identical(other.providerRef, providerRef) ||
                other.providerRef == providerRef) &&
            (identical(other.token, token) || other.token == token) &&
            (identical(other.units, units) || other.units == units) &&
            (identical(other.pointsEarned, pointsEarned) ||
                other.pointsEarned == pointsEarned) &&
            const DeepCollectionEquality().equals(other._metadata, _metadata));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    transactionId,
    message,
    transactionRef,
    providerRef,
    token,
    units,
    pointsEarned,
    const DeepCollectionEquality().hash(_metadata),
  );

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BillPaymentSuccessImplCopyWith<_$BillPaymentSuccessImpl> get copyWith =>
      __$$BillPaymentSuccessImplCopyWithImpl<_$BillPaymentSuccessImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )
    success,
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )
    pending,
    required TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )
    failed,
  }) {
    return success(
      transactionId,
      message,
      transactionRef,
      providerRef,
      token,
      units,
      pointsEarned,
      metadata,
    );
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult? Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
  }) {
    return success?.call(
      transactionId,
      message,
      transactionRef,
      providerRef,
      token,
      units,
      pointsEarned,
      metadata,
    );
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
    required TResult orElse(),
  }) {
    if (success != null) {
      return success(
        transactionId,
        message,
        transactionRef,
        providerRef,
        token,
        units,
        pointsEarned,
        metadata,
      );
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(BillPaymentSuccess value) success,
    required TResult Function(BillPaymentPending value) pending,
    required TResult Function(BillPaymentFailed value) failed,
  }) {
    return success(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(BillPaymentSuccess value)? success,
    TResult? Function(BillPaymentPending value)? pending,
    TResult? Function(BillPaymentFailed value)? failed,
  }) {
    return success?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(BillPaymentSuccess value)? success,
    TResult Function(BillPaymentPending value)? pending,
    TResult Function(BillPaymentFailed value)? failed,
    required TResult orElse(),
  }) {
    if (success != null) {
      return success(this);
    }
    return orElse();
  }

  @override
  Map<String, dynamic> toJson() {
    return _$$BillPaymentSuccessImplToJson(this);
  }
}

abstract class BillPaymentSuccess implements BillPaymentResult {
  const factory BillPaymentSuccess({
    required final String transactionId,
    required final String message,
    final String? transactionRef,
    final String? providerRef,
    final String? token,
    final String? units,
    final int? pointsEarned,
    final Map<String, dynamic>? metadata,
  }) = _$BillPaymentSuccessImpl;

  factory BillPaymentSuccess.fromJson(Map<String, dynamic> json) =
      _$BillPaymentSuccessImpl.fromJson;

  @override
  String get transactionId;
  @override
  String get message;
  String? get transactionRef;
  String? get providerRef;
  String? get token;
  String? get units;
  int? get pointsEarned;
  Map<String, dynamic>? get metadata;

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BillPaymentSuccessImplCopyWith<_$BillPaymentSuccessImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$BillPaymentPendingImplCopyWith<$Res>
    implements $BillPaymentResultCopyWith<$Res> {
  factory _$$BillPaymentPendingImplCopyWith(
    _$BillPaymentPendingImpl value,
    $Res Function(_$BillPaymentPendingImpl) then,
  ) = __$$BillPaymentPendingImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String transactionId,
    String message,
    String? transactionRef,
    String? providerRef,
  });
}

/// @nodoc
class __$$BillPaymentPendingImplCopyWithImpl<$Res>
    extends _$BillPaymentResultCopyWithImpl<$Res, _$BillPaymentPendingImpl>
    implements _$$BillPaymentPendingImplCopyWith<$Res> {
  __$$BillPaymentPendingImplCopyWithImpl(
    _$BillPaymentPendingImpl _value,
    $Res Function(_$BillPaymentPendingImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? transactionId = null,
    Object? message = null,
    Object? transactionRef = freezed,
    Object? providerRef = freezed,
  }) {
    return _then(
      _$BillPaymentPendingImpl(
        transactionId: null == transactionId
            ? _value.transactionId
            : transactionId // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        transactionRef: freezed == transactionRef
            ? _value.transactionRef
            : transactionRef // ignore: cast_nullable_to_non_nullable
                  as String?,
        providerRef: freezed == providerRef
            ? _value.providerRef
            : providerRef // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$BillPaymentPendingImpl implements BillPaymentPending {
  const _$BillPaymentPendingImpl({
    required this.transactionId,
    required this.message,
    this.transactionRef,
    this.providerRef,
    final String? $type,
  }) : $type = $type ?? 'pending';

  factory _$BillPaymentPendingImpl.fromJson(Map<String, dynamic> json) =>
      _$$BillPaymentPendingImplFromJson(json);

  @override
  final String transactionId;
  @override
  final String message;
  @override
  final String? transactionRef;
  @override
  final String? providerRef;

  @JsonKey(name: 'runtimeType')
  final String $type;

  @override
  String toString() {
    return 'BillPaymentResult.pending(transactionId: $transactionId, message: $message, transactionRef: $transactionRef, providerRef: $providerRef)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BillPaymentPendingImpl &&
            (identical(other.transactionId, transactionId) ||
                other.transactionId == transactionId) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.transactionRef, transactionRef) ||
                other.transactionRef == transactionRef) &&
            (identical(other.providerRef, providerRef) ||
                other.providerRef == providerRef));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    transactionId,
    message,
    transactionRef,
    providerRef,
  );

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BillPaymentPendingImplCopyWith<_$BillPaymentPendingImpl> get copyWith =>
      __$$BillPaymentPendingImplCopyWithImpl<_$BillPaymentPendingImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )
    success,
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )
    pending,
    required TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )
    failed,
  }) {
    return pending(transactionId, message, transactionRef, providerRef);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult? Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
  }) {
    return pending?.call(transactionId, message, transactionRef, providerRef);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
    required TResult orElse(),
  }) {
    if (pending != null) {
      return pending(transactionId, message, transactionRef, providerRef);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(BillPaymentSuccess value) success,
    required TResult Function(BillPaymentPending value) pending,
    required TResult Function(BillPaymentFailed value) failed,
  }) {
    return pending(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(BillPaymentSuccess value)? success,
    TResult? Function(BillPaymentPending value)? pending,
    TResult? Function(BillPaymentFailed value)? failed,
  }) {
    return pending?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(BillPaymentSuccess value)? success,
    TResult Function(BillPaymentPending value)? pending,
    TResult Function(BillPaymentFailed value)? failed,
    required TResult orElse(),
  }) {
    if (pending != null) {
      return pending(this);
    }
    return orElse();
  }

  @override
  Map<String, dynamic> toJson() {
    return _$$BillPaymentPendingImplToJson(this);
  }
}

abstract class BillPaymentPending implements BillPaymentResult {
  const factory BillPaymentPending({
    required final String transactionId,
    required final String message,
    final String? transactionRef,
    final String? providerRef,
  }) = _$BillPaymentPendingImpl;

  factory BillPaymentPending.fromJson(Map<String, dynamic> json) =
      _$BillPaymentPendingImpl.fromJson;

  @override
  String get transactionId;
  @override
  String get message;
  String? get transactionRef;
  String? get providerRef;

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BillPaymentPendingImplCopyWith<_$BillPaymentPendingImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class _$$BillPaymentFailedImplCopyWith<$Res>
    implements $BillPaymentResultCopyWith<$Res> {
  factory _$$BillPaymentFailedImplCopyWith(
    _$BillPaymentFailedImpl value,
    $Res Function(_$BillPaymentFailedImpl) then,
  ) = __$$BillPaymentFailedImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String message,
    String? transactionId,
    String? errorCode,
    Map<String, dynamic>? metadata,
  });
}

/// @nodoc
class __$$BillPaymentFailedImplCopyWithImpl<$Res>
    extends _$BillPaymentResultCopyWithImpl<$Res, _$BillPaymentFailedImpl>
    implements _$$BillPaymentFailedImplCopyWith<$Res> {
  __$$BillPaymentFailedImplCopyWithImpl(
    _$BillPaymentFailedImpl _value,
    $Res Function(_$BillPaymentFailedImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? message = null,
    Object? transactionId = freezed,
    Object? errorCode = freezed,
    Object? metadata = freezed,
  }) {
    return _then(
      _$BillPaymentFailedImpl(
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        transactionId: freezed == transactionId
            ? _value.transactionId
            : transactionId // ignore: cast_nullable_to_non_nullable
                  as String?,
        errorCode: freezed == errorCode
            ? _value.errorCode
            : errorCode // ignore: cast_nullable_to_non_nullable
                  as String?,
        metadata: freezed == metadata
            ? _value._metadata
            : metadata // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$BillPaymentFailedImpl implements BillPaymentFailed {
  const _$BillPaymentFailedImpl({
    required this.message,
    this.transactionId,
    this.errorCode,
    final Map<String, dynamic>? metadata,
    final String? $type,
  }) : _metadata = metadata,
       $type = $type ?? 'failed';

  factory _$BillPaymentFailedImpl.fromJson(Map<String, dynamic> json) =>
      _$$BillPaymentFailedImplFromJson(json);

  @override
  final String message;
  @override
  final String? transactionId;
  @override
  final String? errorCode;
  final Map<String, dynamic>? _metadata;
  @override
  Map<String, dynamic>? get metadata {
    final value = _metadata;
    if (value == null) return null;
    if (_metadata is EqualUnmodifiableMapView) return _metadata;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @JsonKey(name: 'runtimeType')
  final String $type;

  @override
  String toString() {
    return 'BillPaymentResult.failed(message: $message, transactionId: $transactionId, errorCode: $errorCode, metadata: $metadata)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BillPaymentFailedImpl &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.transactionId, transactionId) ||
                other.transactionId == transactionId) &&
            (identical(other.errorCode, errorCode) ||
                other.errorCode == errorCode) &&
            const DeepCollectionEquality().equals(other._metadata, _metadata));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    message,
    transactionId,
    errorCode,
    const DeepCollectionEquality().hash(_metadata),
  );

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BillPaymentFailedImplCopyWith<_$BillPaymentFailedImpl> get copyWith =>
      __$$BillPaymentFailedImplCopyWithImpl<_$BillPaymentFailedImpl>(
        this,
        _$identity,
      );

  @override
  @optionalTypeArgs
  TResult when<TResult extends Object?>({
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )
    success,
    required TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )
    pending,
    required TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )
    failed,
  }) {
    return failed(message, transactionId, errorCode, metadata);
  }

  @override
  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>({
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult? Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult? Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
  }) {
    return failed?.call(message, transactionId, errorCode, metadata);
  }

  @override
  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>({
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
      String? token,
      String? units,
      int? pointsEarned,
      Map<String, dynamic>? metadata,
    )?
    success,
    TResult Function(
      String transactionId,
      String message,
      String? transactionRef,
      String? providerRef,
    )?
    pending,
    TResult Function(
      String message,
      String? transactionId,
      String? errorCode,
      Map<String, dynamic>? metadata,
    )?
    failed,
    required TResult orElse(),
  }) {
    if (failed != null) {
      return failed(message, transactionId, errorCode, metadata);
    }
    return orElse();
  }

  @override
  @optionalTypeArgs
  TResult map<TResult extends Object?>({
    required TResult Function(BillPaymentSuccess value) success,
    required TResult Function(BillPaymentPending value) pending,
    required TResult Function(BillPaymentFailed value) failed,
  }) {
    return failed(this);
  }

  @override
  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>({
    TResult? Function(BillPaymentSuccess value)? success,
    TResult? Function(BillPaymentPending value)? pending,
    TResult? Function(BillPaymentFailed value)? failed,
  }) {
    return failed?.call(this);
  }

  @override
  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>({
    TResult Function(BillPaymentSuccess value)? success,
    TResult Function(BillPaymentPending value)? pending,
    TResult Function(BillPaymentFailed value)? failed,
    required TResult orElse(),
  }) {
    if (failed != null) {
      return failed(this);
    }
    return orElse();
  }

  @override
  Map<String, dynamic> toJson() {
    return _$$BillPaymentFailedImplToJson(this);
  }
}

abstract class BillPaymentFailed implements BillPaymentResult {
  const factory BillPaymentFailed({
    required final String message,
    final String? transactionId,
    final String? errorCode,
    final Map<String, dynamic>? metadata,
  }) = _$BillPaymentFailedImpl;

  factory BillPaymentFailed.fromJson(Map<String, dynamic> json) =
      _$BillPaymentFailedImpl.fromJson;

  @override
  String get message;
  @override
  String? get transactionId;
  String? get errorCode;
  Map<String, dynamic>? get metadata;

  /// Create a copy of BillPaymentResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BillPaymentFailedImplCopyWith<_$BillPaymentFailedImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
