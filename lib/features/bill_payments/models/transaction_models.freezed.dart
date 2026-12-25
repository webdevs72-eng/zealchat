// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transaction_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

PurchaseResult _$PurchaseResultFromJson(Map<String, dynamic> json) {
  return _PurchaseResult.fromJson(json);
}

/// @nodoc
mixin _$PurchaseResult {
  bool get success => throw _privateConstructorUsedError;
  String get transactionId => throw _privateConstructorUsedError;
  String? get transactionRef => throw _privateConstructorUsedError;
  String? get providerRef => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  String get message => throw _privateConstructorUsedError;
  String? get token => throw _privateConstructorUsedError;
  String? get units => throw _privateConstructorUsedError;
  int? get pointsEarned => throw _privateConstructorUsedError;
  String? get errorMessage => throw _privateConstructorUsedError;

  /// Serializes this PurchaseResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of PurchaseResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PurchaseResultCopyWith<PurchaseResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PurchaseResultCopyWith<$Res> {
  factory $PurchaseResultCopyWith(
    PurchaseResult value,
    $Res Function(PurchaseResult) then,
  ) = _$PurchaseResultCopyWithImpl<$Res, PurchaseResult>;
  @useResult
  $Res call({
    bool success,
    String transactionId,
    String? transactionRef,
    String? providerRef,
    String status,
    String message,
    String? token,
    String? units,
    int? pointsEarned,
    String? errorMessage,
  });
}

/// @nodoc
class _$PurchaseResultCopyWithImpl<$Res, $Val extends PurchaseResult>
    implements $PurchaseResultCopyWith<$Res> {
  _$PurchaseResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of PurchaseResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? success = null,
    Object? transactionId = null,
    Object? transactionRef = freezed,
    Object? providerRef = freezed,
    Object? status = null,
    Object? message = null,
    Object? token = freezed,
    Object? units = freezed,
    Object? pointsEarned = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _value.copyWith(
            success: null == success
                ? _value.success
                : success // ignore: cast_nullable_to_non_nullable
                      as bool,
            transactionId: null == transactionId
                ? _value.transactionId
                : transactionId // ignore: cast_nullable_to_non_nullable
                      as String,
            transactionRef: freezed == transactionRef
                ? _value.transactionRef
                : transactionRef // ignore: cast_nullable_to_non_nullable
                      as String?,
            providerRef: freezed == providerRef
                ? _value.providerRef
                : providerRef // ignore: cast_nullable_to_non_nullable
                      as String?,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            message: null == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String,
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
            errorMessage: freezed == errorMessage
                ? _value.errorMessage
                : errorMessage // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$PurchaseResultImplCopyWith<$Res>
    implements $PurchaseResultCopyWith<$Res> {
  factory _$$PurchaseResultImplCopyWith(
    _$PurchaseResultImpl value,
    $Res Function(_$PurchaseResultImpl) then,
  ) = __$$PurchaseResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    bool success,
    String transactionId,
    String? transactionRef,
    String? providerRef,
    String status,
    String message,
    String? token,
    String? units,
    int? pointsEarned,
    String? errorMessage,
  });
}

/// @nodoc
class __$$PurchaseResultImplCopyWithImpl<$Res>
    extends _$PurchaseResultCopyWithImpl<$Res, _$PurchaseResultImpl>
    implements _$$PurchaseResultImplCopyWith<$Res> {
  __$$PurchaseResultImplCopyWithImpl(
    _$PurchaseResultImpl _value,
    $Res Function(_$PurchaseResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of PurchaseResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? success = null,
    Object? transactionId = null,
    Object? transactionRef = freezed,
    Object? providerRef = freezed,
    Object? status = null,
    Object? message = null,
    Object? token = freezed,
    Object? units = freezed,
    Object? pointsEarned = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _$PurchaseResultImpl(
        success: null == success
            ? _value.success
            : success // ignore: cast_nullable_to_non_nullable
                  as bool,
        transactionId: null == transactionId
            ? _value.transactionId
            : transactionId // ignore: cast_nullable_to_non_nullable
                  as String,
        transactionRef: freezed == transactionRef
            ? _value.transactionRef
            : transactionRef // ignore: cast_nullable_to_non_nullable
                  as String?,
        providerRef: freezed == providerRef
            ? _value.providerRef
            : providerRef // ignore: cast_nullable_to_non_nullable
                  as String?,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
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
        errorMessage: freezed == errorMessage
            ? _value.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$PurchaseResultImpl implements _PurchaseResult {
  const _$PurchaseResultImpl({
    required this.success,
    required this.transactionId,
    this.transactionRef,
    this.providerRef,
    required this.status,
    required this.message,
    this.token,
    this.units,
    this.pointsEarned,
    this.errorMessage,
  });

  factory _$PurchaseResultImpl.fromJson(Map<String, dynamic> json) =>
      _$$PurchaseResultImplFromJson(json);

  @override
  final bool success;
  @override
  final String transactionId;
  @override
  final String? transactionRef;
  @override
  final String? providerRef;
  @override
  final String status;
  @override
  final String message;
  @override
  final String? token;
  @override
  final String? units;
  @override
  final int? pointsEarned;
  @override
  final String? errorMessage;

  @override
  String toString() {
    return 'PurchaseResult(success: $success, transactionId: $transactionId, transactionRef: $transactionRef, providerRef: $providerRef, status: $status, message: $message, token: $token, units: $units, pointsEarned: $pointsEarned, errorMessage: $errorMessage)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PurchaseResultImpl &&
            (identical(other.success, success) || other.success == success) &&
            (identical(other.transactionId, transactionId) ||
                other.transactionId == transactionId) &&
            (identical(other.transactionRef, transactionRef) ||
                other.transactionRef == transactionRef) &&
            (identical(other.providerRef, providerRef) ||
                other.providerRef == providerRef) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.token, token) || other.token == token) &&
            (identical(other.units, units) || other.units == units) &&
            (identical(other.pointsEarned, pointsEarned) ||
                other.pointsEarned == pointsEarned) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    success,
    transactionId,
    transactionRef,
    providerRef,
    status,
    message,
    token,
    units,
    pointsEarned,
    errorMessage,
  );

  /// Create a copy of PurchaseResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PurchaseResultImplCopyWith<_$PurchaseResultImpl> get copyWith =>
      __$$PurchaseResultImplCopyWithImpl<_$PurchaseResultImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$PurchaseResultImplToJson(this);
  }
}

abstract class _PurchaseResult implements PurchaseResult {
  const factory _PurchaseResult({
    required final bool success,
    required final String transactionId,
    final String? transactionRef,
    final String? providerRef,
    required final String status,
    required final String message,
    final String? token,
    final String? units,
    final int? pointsEarned,
    final String? errorMessage,
  }) = _$PurchaseResultImpl;

  factory _PurchaseResult.fromJson(Map<String, dynamic> json) =
      _$PurchaseResultImpl.fromJson;

  @override
  bool get success;
  @override
  String get transactionId;
  @override
  String? get transactionRef;
  @override
  String? get providerRef;
  @override
  String get status;
  @override
  String get message;
  @override
  String? get token;
  @override
  String? get units;
  @override
  int? get pointsEarned;
  @override
  String? get errorMessage;

  /// Create a copy of PurchaseResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PurchaseResultImplCopyWith<_$PurchaseResultImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
