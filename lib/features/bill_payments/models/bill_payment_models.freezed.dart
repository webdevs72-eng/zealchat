// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bill_payment_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

MobileNetwork _$MobileNetworkFromJson(Map<String, dynamic> json) {
  return _MobileNetwork.fromJson(json);
}

/// @nodoc
mixin _$MobileNetwork {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String? get logoUrl => throw _privateConstructorUsedError;
  String? get color => throw _privateConstructorUsedError;

  /// Serializes this MobileNetwork to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MobileNetwork
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MobileNetworkCopyWith<MobileNetwork> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MobileNetworkCopyWith<$Res> {
  factory $MobileNetworkCopyWith(
    MobileNetwork value,
    $Res Function(MobileNetwork) then,
  ) = _$MobileNetworkCopyWithImpl<$Res, MobileNetwork>;
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class _$MobileNetworkCopyWithImpl<$Res, $Val extends MobileNetwork>
    implements $MobileNetworkCopyWith<$Res> {
  _$MobileNetworkCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MobileNetwork
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            logoUrl: freezed == logoUrl
                ? _value.logoUrl
                : logoUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            color: freezed == color
                ? _value.color
                : color // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MobileNetworkImplCopyWith<$Res>
    implements $MobileNetworkCopyWith<$Res> {
  factory _$$MobileNetworkImplCopyWith(
    _$MobileNetworkImpl value,
    $Res Function(_$MobileNetworkImpl) then,
  ) = __$$MobileNetworkImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class __$$MobileNetworkImplCopyWithImpl<$Res>
    extends _$MobileNetworkCopyWithImpl<$Res, _$MobileNetworkImpl>
    implements _$$MobileNetworkImplCopyWith<$Res> {
  __$$MobileNetworkImplCopyWithImpl(
    _$MobileNetworkImpl _value,
    $Res Function(_$MobileNetworkImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MobileNetwork
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _$MobileNetworkImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        logoUrl: freezed == logoUrl
            ? _value.logoUrl
            : logoUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        color: freezed == color
            ? _value.color
            : color // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MobileNetworkImpl implements _MobileNetwork {
  const _$MobileNetworkImpl({
    required this.id,
    required this.name,
    required this.displayName,
    this.logoUrl,
    this.color,
  });

  factory _$MobileNetworkImpl.fromJson(Map<String, dynamic> json) =>
      _$$MobileNetworkImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String displayName;
  @override
  final String? logoUrl;
  @override
  final String? color;

  @override
  String toString() {
    return 'MobileNetwork(id: $id, name: $name, displayName: $displayName, logoUrl: $logoUrl, color: $color)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MobileNetworkImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl) &&
            (identical(other.color, color) || other.color == color));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, name, displayName, logoUrl, color);

  /// Create a copy of MobileNetwork
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MobileNetworkImplCopyWith<_$MobileNetworkImpl> get copyWith =>
      __$$MobileNetworkImplCopyWithImpl<_$MobileNetworkImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MobileNetworkImplToJson(this);
  }
}

abstract class _MobileNetwork implements MobileNetwork {
  const factory _MobileNetwork({
    required final String id,
    required final String name,
    required final String displayName,
    final String? logoUrl,
    final String? color,
  }) = _$MobileNetworkImpl;

  factory _MobileNetwork.fromJson(Map<String, dynamic> json) =
      _$MobileNetworkImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get displayName;
  @override
  String? get logoUrl;
  @override
  String? get color;

  /// Create a copy of MobileNetwork
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MobileNetworkImplCopyWith<_$MobileNetworkImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

CableProvider _$CableProviderFromJson(Map<String, dynamic> json) {
  return _CableProvider.fromJson(json);
}

/// @nodoc
mixin _$CableProvider {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String? get logoUrl => throw _privateConstructorUsedError;
  String? get color => throw _privateConstructorUsedError;

  /// Serializes this CableProvider to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CableProvider
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CableProviderCopyWith<CableProvider> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CableProviderCopyWith<$Res> {
  factory $CableProviderCopyWith(
    CableProvider value,
    $Res Function(CableProvider) then,
  ) = _$CableProviderCopyWithImpl<$Res, CableProvider>;
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class _$CableProviderCopyWithImpl<$Res, $Val extends CableProvider>
    implements $CableProviderCopyWith<$Res> {
  _$CableProviderCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CableProvider
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            logoUrl: freezed == logoUrl
                ? _value.logoUrl
                : logoUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            color: freezed == color
                ? _value.color
                : color // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CableProviderImplCopyWith<$Res>
    implements $CableProviderCopyWith<$Res> {
  factory _$$CableProviderImplCopyWith(
    _$CableProviderImpl value,
    $Res Function(_$CableProviderImpl) then,
  ) = __$$CableProviderImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class __$$CableProviderImplCopyWithImpl<$Res>
    extends _$CableProviderCopyWithImpl<$Res, _$CableProviderImpl>
    implements _$$CableProviderImplCopyWith<$Res> {
  __$$CableProviderImplCopyWithImpl(
    _$CableProviderImpl _value,
    $Res Function(_$CableProviderImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CableProvider
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _$CableProviderImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        logoUrl: freezed == logoUrl
            ? _value.logoUrl
            : logoUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        color: freezed == color
            ? _value.color
            : color // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CableProviderImpl implements _CableProvider {
  const _$CableProviderImpl({
    required this.id,
    required this.name,
    required this.displayName,
    this.logoUrl,
    this.color,
  });

  factory _$CableProviderImpl.fromJson(Map<String, dynamic> json) =>
      _$$CableProviderImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String displayName;
  @override
  final String? logoUrl;
  @override
  final String? color;

  @override
  String toString() {
    return 'CableProvider(id: $id, name: $name, displayName: $displayName, logoUrl: $logoUrl, color: $color)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CableProviderImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl) &&
            (identical(other.color, color) || other.color == color));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, name, displayName, logoUrl, color);

  /// Create a copy of CableProvider
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CableProviderImplCopyWith<_$CableProviderImpl> get copyWith =>
      __$$CableProviderImplCopyWithImpl<_$CableProviderImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CableProviderImplToJson(this);
  }
}

abstract class _CableProvider implements CableProvider {
  const factory _CableProvider({
    required final String id,
    required final String name,
    required final String displayName,
    final String? logoUrl,
    final String? color,
  }) = _$CableProviderImpl;

  factory _CableProvider.fromJson(Map<String, dynamic> json) =
      _$CableProviderImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get displayName;
  @override
  String? get logoUrl;
  @override
  String? get color;

  /// Create a copy of CableProvider
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CableProviderImplCopyWith<_$CableProviderImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

ElectricityDisco _$ElectricityDiscoFromJson(Map<String, dynamic> json) {
  return _ElectricityDisco.fromJson(json);
}

/// @nodoc
mixin _$ElectricityDisco {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String? get logoUrl => throw _privateConstructorUsedError;
  String? get color => throw _privateConstructorUsedError;

  /// Serializes this ElectricityDisco to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ElectricityDisco
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ElectricityDiscoCopyWith<ElectricityDisco> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ElectricityDiscoCopyWith<$Res> {
  factory $ElectricityDiscoCopyWith(
    ElectricityDisco value,
    $Res Function(ElectricityDisco) then,
  ) = _$ElectricityDiscoCopyWithImpl<$Res, ElectricityDisco>;
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class _$ElectricityDiscoCopyWithImpl<$Res, $Val extends ElectricityDisco>
    implements $ElectricityDiscoCopyWith<$Res> {
  _$ElectricityDiscoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ElectricityDisco
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            logoUrl: freezed == logoUrl
                ? _value.logoUrl
                : logoUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            color: freezed == color
                ? _value.color
                : color // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ElectricityDiscoImplCopyWith<$Res>
    implements $ElectricityDiscoCopyWith<$Res> {
  factory _$$ElectricityDiscoImplCopyWith(
    _$ElectricityDiscoImpl value,
    $Res Function(_$ElectricityDiscoImpl) then,
  ) = __$$ElectricityDiscoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class __$$ElectricityDiscoImplCopyWithImpl<$Res>
    extends _$ElectricityDiscoCopyWithImpl<$Res, _$ElectricityDiscoImpl>
    implements _$$ElectricityDiscoImplCopyWith<$Res> {
  __$$ElectricityDiscoImplCopyWithImpl(
    _$ElectricityDiscoImpl _value,
    $Res Function(_$ElectricityDiscoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ElectricityDisco
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _$ElectricityDiscoImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        logoUrl: freezed == logoUrl
            ? _value.logoUrl
            : logoUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        color: freezed == color
            ? _value.color
            : color // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ElectricityDiscoImpl implements _ElectricityDisco {
  const _$ElectricityDiscoImpl({
    required this.id,
    required this.name,
    required this.displayName,
    this.logoUrl,
    this.color,
  });

  factory _$ElectricityDiscoImpl.fromJson(Map<String, dynamic> json) =>
      _$$ElectricityDiscoImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String displayName;
  @override
  final String? logoUrl;
  @override
  final String? color;

  @override
  String toString() {
    return 'ElectricityDisco(id: $id, name: $name, displayName: $displayName, logoUrl: $logoUrl, color: $color)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ElectricityDiscoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl) &&
            (identical(other.color, color) || other.color == color));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, name, displayName, logoUrl, color);

  /// Create a copy of ElectricityDisco
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ElectricityDiscoImplCopyWith<_$ElectricityDiscoImpl> get copyWith =>
      __$$ElectricityDiscoImplCopyWithImpl<_$ElectricityDiscoImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ElectricityDiscoImplToJson(this);
  }
}

abstract class _ElectricityDisco implements ElectricityDisco {
  const factory _ElectricityDisco({
    required final String id,
    required final String name,
    required final String displayName,
    final String? logoUrl,
    final String? color,
  }) = _$ElectricityDiscoImpl;

  factory _ElectricityDisco.fromJson(Map<String, dynamic> json) =
      _$ElectricityDiscoImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get displayName;
  @override
  String? get logoUrl;
  @override
  String? get color;

  /// Create a copy of ElectricityDisco
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ElectricityDiscoImplCopyWith<_$ElectricityDiscoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

BettingProvider _$BettingProviderFromJson(Map<String, dynamic> json) {
  return _BettingProvider.fromJson(json);
}

/// @nodoc
mixin _$BettingProvider {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String? get logoUrl => throw _privateConstructorUsedError;
  String? get color => throw _privateConstructorUsedError;

  /// Serializes this BettingProvider to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of BettingProvider
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BettingProviderCopyWith<BettingProvider> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BettingProviderCopyWith<$Res> {
  factory $BettingProviderCopyWith(
    BettingProvider value,
    $Res Function(BettingProvider) then,
  ) = _$BettingProviderCopyWithImpl<$Res, BettingProvider>;
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class _$BettingProviderCopyWithImpl<$Res, $Val extends BettingProvider>
    implements $BettingProviderCopyWith<$Res> {
  _$BettingProviderCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of BettingProvider
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            logoUrl: freezed == logoUrl
                ? _value.logoUrl
                : logoUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            color: freezed == color
                ? _value.color
                : color // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$BettingProviderImplCopyWith<$Res>
    implements $BettingProviderCopyWith<$Res> {
  factory _$$BettingProviderImplCopyWith(
    _$BettingProviderImpl value,
    $Res Function(_$BettingProviderImpl) then,
  ) = __$$BettingProviderImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String displayName,
    String? logoUrl,
    String? color,
  });
}

/// @nodoc
class __$$BettingProviderImplCopyWithImpl<$Res>
    extends _$BettingProviderCopyWithImpl<$Res, _$BettingProviderImpl>
    implements _$$BettingProviderImplCopyWith<$Res> {
  __$$BettingProviderImplCopyWithImpl(
    _$BettingProviderImpl _value,
    $Res Function(_$BettingProviderImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BettingProvider
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? displayName = null,
    Object? logoUrl = freezed,
    Object? color = freezed,
  }) {
    return _then(
      _$BettingProviderImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        logoUrl: freezed == logoUrl
            ? _value.logoUrl
            : logoUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        color: freezed == color
            ? _value.color
            : color // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$BettingProviderImpl implements _BettingProvider {
  const _$BettingProviderImpl({
    required this.id,
    required this.name,
    required this.displayName,
    this.logoUrl,
    this.color,
  });

  factory _$BettingProviderImpl.fromJson(Map<String, dynamic> json) =>
      _$$BettingProviderImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String displayName;
  @override
  final String? logoUrl;
  @override
  final String? color;

  @override
  String toString() {
    return 'BettingProvider(id: $id, name: $name, displayName: $displayName, logoUrl: $logoUrl, color: $color)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BettingProviderImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl) &&
            (identical(other.color, color) || other.color == color));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, name, displayName, logoUrl, color);

  /// Create a copy of BettingProvider
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BettingProviderImplCopyWith<_$BettingProviderImpl> get copyWith =>
      __$$BettingProviderImplCopyWithImpl<_$BettingProviderImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$BettingProviderImplToJson(this);
  }
}

abstract class _BettingProvider implements BettingProvider {
  const factory _BettingProvider({
    required final String id,
    required final String name,
    required final String displayName,
    final String? logoUrl,
    final String? color,
  }) = _$BettingProviderImpl;

  factory _BettingProvider.fromJson(Map<String, dynamic> json) =
      _$BettingProviderImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get displayName;
  @override
  String? get logoUrl;
  @override
  String? get color;

  /// Create a copy of BettingProvider
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BettingProviderImplCopyWith<_$BettingProviderImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

DataPlan _$DataPlanFromJson(Map<String, dynamic> json) {
  return _DataPlan.fromJson(json);
}

/// @nodoc
mixin _$DataPlan {
  String get planId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  double get amount => throw _privateConstructorUsedError;
  String get validity => throw _privateConstructorUsedError;
  String get dataAmount => throw _privateConstructorUsedError;
  String? get network => throw _privateConstructorUsedError;

  /// Serializes this DataPlan to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DataPlan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DataPlanCopyWith<DataPlan> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DataPlanCopyWith<$Res> {
  factory $DataPlanCopyWith(DataPlan value, $Res Function(DataPlan) then) =
      _$DataPlanCopyWithImpl<$Res, DataPlan>;
  @useResult
  $Res call({
    String planId,
    String name,
    double amount,
    String validity,
    String dataAmount,
    String? network,
  });
}

/// @nodoc
class _$DataPlanCopyWithImpl<$Res, $Val extends DataPlan>
    implements $DataPlanCopyWith<$Res> {
  _$DataPlanCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DataPlan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? planId = null,
    Object? name = null,
    Object? amount = null,
    Object? validity = null,
    Object? dataAmount = null,
    Object? network = freezed,
  }) {
    return _then(
      _value.copyWith(
            planId: null == planId
                ? _value.planId
                : planId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double,
            validity: null == validity
                ? _value.validity
                : validity // ignore: cast_nullable_to_non_nullable
                      as String,
            dataAmount: null == dataAmount
                ? _value.dataAmount
                : dataAmount // ignore: cast_nullable_to_non_nullable
                      as String,
            network: freezed == network
                ? _value.network
                : network // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DataPlanImplCopyWith<$Res>
    implements $DataPlanCopyWith<$Res> {
  factory _$$DataPlanImplCopyWith(
    _$DataPlanImpl value,
    $Res Function(_$DataPlanImpl) then,
  ) = __$$DataPlanImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String planId,
    String name,
    double amount,
    String validity,
    String dataAmount,
    String? network,
  });
}

/// @nodoc
class __$$DataPlanImplCopyWithImpl<$Res>
    extends _$DataPlanCopyWithImpl<$Res, _$DataPlanImpl>
    implements _$$DataPlanImplCopyWith<$Res> {
  __$$DataPlanImplCopyWithImpl(
    _$DataPlanImpl _value,
    $Res Function(_$DataPlanImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DataPlan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? planId = null,
    Object? name = null,
    Object? amount = null,
    Object? validity = null,
    Object? dataAmount = null,
    Object? network = freezed,
  }) {
    return _then(
      _$DataPlanImpl(
        planId: null == planId
            ? _value.planId
            : planId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        validity: null == validity
            ? _value.validity
            : validity // ignore: cast_nullable_to_non_nullable
                  as String,
        dataAmount: null == dataAmount
            ? _value.dataAmount
            : dataAmount // ignore: cast_nullable_to_non_nullable
                  as String,
        network: freezed == network
            ? _value.network
            : network // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DataPlanImpl implements _DataPlan {
  const _$DataPlanImpl({
    required this.planId,
    required this.name,
    required this.amount,
    required this.validity,
    required this.dataAmount,
    this.network,
  });

  factory _$DataPlanImpl.fromJson(Map<String, dynamic> json) =>
      _$$DataPlanImplFromJson(json);

  @override
  final String planId;
  @override
  final String name;
  @override
  final double amount;
  @override
  final String validity;
  @override
  final String dataAmount;
  @override
  final String? network;

  @override
  String toString() {
    return 'DataPlan(planId: $planId, name: $name, amount: $amount, validity: $validity, dataAmount: $dataAmount, network: $network)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DataPlanImpl &&
            (identical(other.planId, planId) || other.planId == planId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.validity, validity) ||
                other.validity == validity) &&
            (identical(other.dataAmount, dataAmount) ||
                other.dataAmount == dataAmount) &&
            (identical(other.network, network) || other.network == network));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    planId,
    name,
    amount,
    validity,
    dataAmount,
    network,
  );

  /// Create a copy of DataPlan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DataPlanImplCopyWith<_$DataPlanImpl> get copyWith =>
      __$$DataPlanImplCopyWithImpl<_$DataPlanImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DataPlanImplToJson(this);
  }
}

abstract class _DataPlan implements DataPlan {
  const factory _DataPlan({
    required final String planId,
    required final String name,
    required final double amount,
    required final String validity,
    required final String dataAmount,
    final String? network,
  }) = _$DataPlanImpl;

  factory _DataPlan.fromJson(Map<String, dynamic> json) =
      _$DataPlanImpl.fromJson;

  @override
  String get planId;
  @override
  String get name;
  @override
  double get amount;
  @override
  String get validity;
  @override
  String get dataAmount;
  @override
  String? get network;

  /// Create a copy of DataPlan
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DataPlanImplCopyWith<_$DataPlanImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

CablePackage _$CablePackageFromJson(Map<String, dynamic> json) {
  return _CablePackage.fromJson(json);
}

/// @nodoc
mixin _$CablePackage {
  String get packageId => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  double get amount => throw _privateConstructorUsedError;
  String get validity => throw _privateConstructorUsedError;
  String? get provider => throw _privateConstructorUsedError;

  /// Serializes this CablePackage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CablePackage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CablePackageCopyWith<CablePackage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CablePackageCopyWith<$Res> {
  factory $CablePackageCopyWith(
    CablePackage value,
    $Res Function(CablePackage) then,
  ) = _$CablePackageCopyWithImpl<$Res, CablePackage>;
  @useResult
  $Res call({
    String packageId,
    String name,
    double amount,
    String validity,
    String? provider,
  });
}

/// @nodoc
class _$CablePackageCopyWithImpl<$Res, $Val extends CablePackage>
    implements $CablePackageCopyWith<$Res> {
  _$CablePackageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CablePackage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? packageId = null,
    Object? name = null,
    Object? amount = null,
    Object? validity = null,
    Object? provider = freezed,
  }) {
    return _then(
      _value.copyWith(
            packageId: null == packageId
                ? _value.packageId
                : packageId // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double,
            validity: null == validity
                ? _value.validity
                : validity // ignore: cast_nullable_to_non_nullable
                      as String,
            provider: freezed == provider
                ? _value.provider
                : provider // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CablePackageImplCopyWith<$Res>
    implements $CablePackageCopyWith<$Res> {
  factory _$$CablePackageImplCopyWith(
    _$CablePackageImpl value,
    $Res Function(_$CablePackageImpl) then,
  ) = __$$CablePackageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String packageId,
    String name,
    double amount,
    String validity,
    String? provider,
  });
}

/// @nodoc
class __$$CablePackageImplCopyWithImpl<$Res>
    extends _$CablePackageCopyWithImpl<$Res, _$CablePackageImpl>
    implements _$$CablePackageImplCopyWith<$Res> {
  __$$CablePackageImplCopyWithImpl(
    _$CablePackageImpl _value,
    $Res Function(_$CablePackageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CablePackage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? packageId = null,
    Object? name = null,
    Object? amount = null,
    Object? validity = null,
    Object? provider = freezed,
  }) {
    return _then(
      _$CablePackageImpl(
        packageId: null == packageId
            ? _value.packageId
            : packageId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        validity: null == validity
            ? _value.validity
            : validity // ignore: cast_nullable_to_non_nullable
                  as String,
        provider: freezed == provider
            ? _value.provider
            : provider // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CablePackageImpl implements _CablePackage {
  const _$CablePackageImpl({
    required this.packageId,
    required this.name,
    required this.amount,
    required this.validity,
    this.provider,
  });

  factory _$CablePackageImpl.fromJson(Map<String, dynamic> json) =>
      _$$CablePackageImplFromJson(json);

  @override
  final String packageId;
  @override
  final String name;
  @override
  final double amount;
  @override
  final String validity;
  @override
  final String? provider;

  @override
  String toString() {
    return 'CablePackage(packageId: $packageId, name: $name, amount: $amount, validity: $validity, provider: $provider)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CablePackageImpl &&
            (identical(other.packageId, packageId) ||
                other.packageId == packageId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.validity, validity) ||
                other.validity == validity) &&
            (identical(other.provider, provider) ||
                other.provider == provider));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, packageId, name, amount, validity, provider);

  /// Create a copy of CablePackage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CablePackageImplCopyWith<_$CablePackageImpl> get copyWith =>
      __$$CablePackageImplCopyWithImpl<_$CablePackageImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CablePackageImplToJson(this);
  }
}

abstract class _CablePackage implements CablePackage {
  const factory _CablePackage({
    required final String packageId,
    required final String name,
    required final double amount,
    required final String validity,
    final String? provider,
  }) = _$CablePackageImpl;

  factory _CablePackage.fromJson(Map<String, dynamic> json) =
      _$CablePackageImpl.fromJson;

  @override
  String get packageId;
  @override
  String get name;
  @override
  double get amount;
  @override
  String get validity;
  @override
  String? get provider;

  /// Create a copy of CablePackage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CablePackageImplCopyWith<_$CablePackageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

CustomerValidation _$CustomerValidationFromJson(Map<String, dynamic> json) {
  return _CustomerValidation.fromJson(json);
}

/// @nodoc
mixin _$CustomerValidation {
  bool get isValid => throw _privateConstructorUsedError;
  String? get customerName => throw _privateConstructorUsedError;
  String? get customerAddress => throw _privateConstructorUsedError;
  String? get currentPlan => throw _privateConstructorUsedError;
  String? get meterType => throw _privateConstructorUsedError;
  String? get errorMessage => throw _privateConstructorUsedError;

  /// Serializes this CustomerValidation to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CustomerValidation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CustomerValidationCopyWith<CustomerValidation> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CustomerValidationCopyWith<$Res> {
  factory $CustomerValidationCopyWith(
    CustomerValidation value,
    $Res Function(CustomerValidation) then,
  ) = _$CustomerValidationCopyWithImpl<$Res, CustomerValidation>;
  @useResult
  $Res call({
    bool isValid,
    String? customerName,
    String? customerAddress,
    String? currentPlan,
    String? meterType,
    String? errorMessage,
  });
}

/// @nodoc
class _$CustomerValidationCopyWithImpl<$Res, $Val extends CustomerValidation>
    implements $CustomerValidationCopyWith<$Res> {
  _$CustomerValidationCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CustomerValidation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isValid = null,
    Object? customerName = freezed,
    Object? customerAddress = freezed,
    Object? currentPlan = freezed,
    Object? meterType = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _value.copyWith(
            isValid: null == isValid
                ? _value.isValid
                : isValid // ignore: cast_nullable_to_non_nullable
                      as bool,
            customerName: freezed == customerName
                ? _value.customerName
                : customerName // ignore: cast_nullable_to_non_nullable
                      as String?,
            customerAddress: freezed == customerAddress
                ? _value.customerAddress
                : customerAddress // ignore: cast_nullable_to_non_nullable
                      as String?,
            currentPlan: freezed == currentPlan
                ? _value.currentPlan
                : currentPlan // ignore: cast_nullable_to_non_nullable
                      as String?,
            meterType: freezed == meterType
                ? _value.meterType
                : meterType // ignore: cast_nullable_to_non_nullable
                      as String?,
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
abstract class _$$CustomerValidationImplCopyWith<$Res>
    implements $CustomerValidationCopyWith<$Res> {
  factory _$$CustomerValidationImplCopyWith(
    _$CustomerValidationImpl value,
    $Res Function(_$CustomerValidationImpl) then,
  ) = __$$CustomerValidationImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    bool isValid,
    String? customerName,
    String? customerAddress,
    String? currentPlan,
    String? meterType,
    String? errorMessage,
  });
}

/// @nodoc
class __$$CustomerValidationImplCopyWithImpl<$Res>
    extends _$CustomerValidationCopyWithImpl<$Res, _$CustomerValidationImpl>
    implements _$$CustomerValidationImplCopyWith<$Res> {
  __$$CustomerValidationImplCopyWithImpl(
    _$CustomerValidationImpl _value,
    $Res Function(_$CustomerValidationImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CustomerValidation
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isValid = null,
    Object? customerName = freezed,
    Object? customerAddress = freezed,
    Object? currentPlan = freezed,
    Object? meterType = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _$CustomerValidationImpl(
        isValid: null == isValid
            ? _value.isValid
            : isValid // ignore: cast_nullable_to_non_nullable
                  as bool,
        customerName: freezed == customerName
            ? _value.customerName
            : customerName // ignore: cast_nullable_to_non_nullable
                  as String?,
        customerAddress: freezed == customerAddress
            ? _value.customerAddress
            : customerAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        currentPlan: freezed == currentPlan
            ? _value.currentPlan
            : currentPlan // ignore: cast_nullable_to_non_nullable
                  as String?,
        meterType: freezed == meterType
            ? _value.meterType
            : meterType // ignore: cast_nullable_to_non_nullable
                  as String?,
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
class _$CustomerValidationImpl implements _CustomerValidation {
  const _$CustomerValidationImpl({
    required this.isValid,
    this.customerName,
    this.customerAddress,
    this.currentPlan,
    this.meterType,
    this.errorMessage,
  });

  factory _$CustomerValidationImpl.fromJson(Map<String, dynamic> json) =>
      _$$CustomerValidationImplFromJson(json);

  @override
  final bool isValid;
  @override
  final String? customerName;
  @override
  final String? customerAddress;
  @override
  final String? currentPlan;
  @override
  final String? meterType;
  @override
  final String? errorMessage;

  @override
  String toString() {
    return 'CustomerValidation(isValid: $isValid, customerName: $customerName, customerAddress: $customerAddress, currentPlan: $currentPlan, meterType: $meterType, errorMessage: $errorMessage)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CustomerValidationImpl &&
            (identical(other.isValid, isValid) || other.isValid == isValid) &&
            (identical(other.customerName, customerName) ||
                other.customerName == customerName) &&
            (identical(other.customerAddress, customerAddress) ||
                other.customerAddress == customerAddress) &&
            (identical(other.currentPlan, currentPlan) ||
                other.currentPlan == currentPlan) &&
            (identical(other.meterType, meterType) ||
                other.meterType == meterType) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    isValid,
    customerName,
    customerAddress,
    currentPlan,
    meterType,
    errorMessage,
  );

  /// Create a copy of CustomerValidation
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CustomerValidationImplCopyWith<_$CustomerValidationImpl> get copyWith =>
      __$$CustomerValidationImplCopyWithImpl<_$CustomerValidationImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$CustomerValidationImplToJson(this);
  }
}

abstract class _CustomerValidation implements CustomerValidation {
  const factory _CustomerValidation({
    required final bool isValid,
    final String? customerName,
    final String? customerAddress,
    final String? currentPlan,
    final String? meterType,
    final String? errorMessage,
  }) = _$CustomerValidationImpl;

  factory _CustomerValidation.fromJson(Map<String, dynamic> json) =
      _$CustomerValidationImpl.fromJson;

  @override
  bool get isValid;
  @override
  String? get customerName;
  @override
  String? get customerAddress;
  @override
  String? get currentPlan;
  @override
  String? get meterType;
  @override
  String? get errorMessage;

  /// Create a copy of CustomerValidation
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CustomerValidationImplCopyWith<_$CustomerValidationImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

BillPaymentTransaction _$BillPaymentTransactionFromJson(
  Map<String, dynamic> json,
) {
  return _BillPaymentTransaction.fromJson(json);
}

/// @nodoc
mixin _$BillPaymentTransaction {
  String get id => throw _privateConstructorUsedError;
  String get userId => throw _privateConstructorUsedError;
  String get billType => throw _privateConstructorUsedError;
  double get amount => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get completedAt => throw _privateConstructorUsedError;
  String? get providerRef => throw _privateConstructorUsedError;
  String? get token => throw _privateConstructorUsedError;
  String? get units => throw _privateConstructorUsedError;
  String? get message => throw _privateConstructorUsedError;
  String? get errorMessage =>
      throw _privateConstructorUsedError; // Transaction-specific identifiers
  String? get phone => throw _privateConstructorUsedError;
  String? get meterNumber => throw _privateConstructorUsedError;
  String? get smartcard => throw _privateConstructorUsedError;
  String? get customerId => throw _privateConstructorUsedError;
  Map<String, dynamic>? get metadata => throw _privateConstructorUsedError;

  /// Serializes this BillPaymentTransaction to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of BillPaymentTransaction
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BillPaymentTransactionCopyWith<BillPaymentTransaction> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BillPaymentTransactionCopyWith<$Res> {
  factory $BillPaymentTransactionCopyWith(
    BillPaymentTransaction value,
    $Res Function(BillPaymentTransaction) then,
  ) = _$BillPaymentTransactionCopyWithImpl<$Res, BillPaymentTransaction>;
  @useResult
  $Res call({
    String id,
    String userId,
    String billType,
    double amount,
    String status,
    DateTime? createdAt,
    DateTime? completedAt,
    String? providerRef,
    String? token,
    String? units,
    String? message,
    String? errorMessage,
    String? phone,
    String? meterNumber,
    String? smartcard,
    String? customerId,
    Map<String, dynamic>? metadata,
  });
}

/// @nodoc
class _$BillPaymentTransactionCopyWithImpl<
  $Res,
  $Val extends BillPaymentTransaction
>
    implements $BillPaymentTransactionCopyWith<$Res> {
  _$BillPaymentTransactionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of BillPaymentTransaction
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? billType = null,
    Object? amount = null,
    Object? status = null,
    Object? createdAt = freezed,
    Object? completedAt = freezed,
    Object? providerRef = freezed,
    Object? token = freezed,
    Object? units = freezed,
    Object? message = freezed,
    Object? errorMessage = freezed,
    Object? phone = freezed,
    Object? meterNumber = freezed,
    Object? smartcard = freezed,
    Object? customerId = freezed,
    Object? metadata = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            userId: null == userId
                ? _value.userId
                : userId // ignore: cast_nullable_to_non_nullable
                      as String,
            billType: null == billType
                ? _value.billType
                : billType // ignore: cast_nullable_to_non_nullable
                      as String,
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            completedAt: freezed == completedAt
                ? _value.completedAt
                : completedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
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
            message: freezed == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String?,
            errorMessage: freezed == errorMessage
                ? _value.errorMessage
                : errorMessage // ignore: cast_nullable_to_non_nullable
                      as String?,
            phone: freezed == phone
                ? _value.phone
                : phone // ignore: cast_nullable_to_non_nullable
                      as String?,
            meterNumber: freezed == meterNumber
                ? _value.meterNumber
                : meterNumber // ignore: cast_nullable_to_non_nullable
                      as String?,
            smartcard: freezed == smartcard
                ? _value.smartcard
                : smartcard // ignore: cast_nullable_to_non_nullable
                      as String?,
            customerId: freezed == customerId
                ? _value.customerId
                : customerId // ignore: cast_nullable_to_non_nullable
                      as String?,
            metadata: freezed == metadata
                ? _value.metadata
                : metadata // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$BillPaymentTransactionImplCopyWith<$Res>
    implements $BillPaymentTransactionCopyWith<$Res> {
  factory _$$BillPaymentTransactionImplCopyWith(
    _$BillPaymentTransactionImpl value,
    $Res Function(_$BillPaymentTransactionImpl) then,
  ) = __$$BillPaymentTransactionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String userId,
    String billType,
    double amount,
    String status,
    DateTime? createdAt,
    DateTime? completedAt,
    String? providerRef,
    String? token,
    String? units,
    String? message,
    String? errorMessage,
    String? phone,
    String? meterNumber,
    String? smartcard,
    String? customerId,
    Map<String, dynamic>? metadata,
  });
}

/// @nodoc
class __$$BillPaymentTransactionImplCopyWithImpl<$Res>
    extends
        _$BillPaymentTransactionCopyWithImpl<$Res, _$BillPaymentTransactionImpl>
    implements _$$BillPaymentTransactionImplCopyWith<$Res> {
  __$$BillPaymentTransactionImplCopyWithImpl(
    _$BillPaymentTransactionImpl _value,
    $Res Function(_$BillPaymentTransactionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BillPaymentTransaction
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? userId = null,
    Object? billType = null,
    Object? amount = null,
    Object? status = null,
    Object? createdAt = freezed,
    Object? completedAt = freezed,
    Object? providerRef = freezed,
    Object? token = freezed,
    Object? units = freezed,
    Object? message = freezed,
    Object? errorMessage = freezed,
    Object? phone = freezed,
    Object? meterNumber = freezed,
    Object? smartcard = freezed,
    Object? customerId = freezed,
    Object? metadata = freezed,
  }) {
    return _then(
      _$BillPaymentTransactionImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        userId: null == userId
            ? _value.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String,
        billType: null == billType
            ? _value.billType
            : billType // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        completedAt: freezed == completedAt
            ? _value.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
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
        message: freezed == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String?,
        errorMessage: freezed == errorMessage
            ? _value.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        phone: freezed == phone
            ? _value.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String?,
        meterNumber: freezed == meterNumber
            ? _value.meterNumber
            : meterNumber // ignore: cast_nullable_to_non_nullable
                  as String?,
        smartcard: freezed == smartcard
            ? _value.smartcard
            : smartcard // ignore: cast_nullable_to_non_nullable
                  as String?,
        customerId: freezed == customerId
            ? _value.customerId
            : customerId // ignore: cast_nullable_to_non_nullable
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
class _$BillPaymentTransactionImpl implements _BillPaymentTransaction {
  const _$BillPaymentTransactionImpl({
    required this.id,
    required this.userId,
    required this.billType,
    required this.amount,
    required this.status,
    this.createdAt,
    this.completedAt,
    this.providerRef,
    this.token,
    this.units,
    this.message,
    this.errorMessage,
    this.phone,
    this.meterNumber,
    this.smartcard,
    this.customerId,
    final Map<String, dynamic>? metadata,
  }) : _metadata = metadata;

  factory _$BillPaymentTransactionImpl.fromJson(Map<String, dynamic> json) =>
      _$$BillPaymentTransactionImplFromJson(json);

  @override
  final String id;
  @override
  final String userId;
  @override
  final String billType;
  @override
  final double amount;
  @override
  final String status;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? completedAt;
  @override
  final String? providerRef;
  @override
  final String? token;
  @override
  final String? units;
  @override
  final String? message;
  @override
  final String? errorMessage;
  // Transaction-specific identifiers
  @override
  final String? phone;
  @override
  final String? meterNumber;
  @override
  final String? smartcard;
  @override
  final String? customerId;
  final Map<String, dynamic>? _metadata;
  @override
  Map<String, dynamic>? get metadata {
    final value = _metadata;
    if (value == null) return null;
    if (_metadata is EqualUnmodifiableMapView) return _metadata;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'BillPaymentTransaction(id: $id, userId: $userId, billType: $billType, amount: $amount, status: $status, createdAt: $createdAt, completedAt: $completedAt, providerRef: $providerRef, token: $token, units: $units, message: $message, errorMessage: $errorMessage, phone: $phone, meterNumber: $meterNumber, smartcard: $smartcard, customerId: $customerId, metadata: $metadata)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BillPaymentTransactionImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.billType, billType) ||
                other.billType == billType) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.completedAt, completedAt) ||
                other.completedAt == completedAt) &&
            (identical(other.providerRef, providerRef) ||
                other.providerRef == providerRef) &&
            (identical(other.token, token) || other.token == token) &&
            (identical(other.units, units) || other.units == units) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.meterNumber, meterNumber) ||
                other.meterNumber == meterNumber) &&
            (identical(other.smartcard, smartcard) ||
                other.smartcard == smartcard) &&
            (identical(other.customerId, customerId) ||
                other.customerId == customerId) &&
            const DeepCollectionEquality().equals(other._metadata, _metadata));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    userId,
    billType,
    amount,
    status,
    createdAt,
    completedAt,
    providerRef,
    token,
    units,
    message,
    errorMessage,
    phone,
    meterNumber,
    smartcard,
    customerId,
    const DeepCollectionEquality().hash(_metadata),
  );

  /// Create a copy of BillPaymentTransaction
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BillPaymentTransactionImplCopyWith<_$BillPaymentTransactionImpl>
  get copyWith =>
      __$$BillPaymentTransactionImplCopyWithImpl<_$BillPaymentTransactionImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$BillPaymentTransactionImplToJson(this);
  }
}

abstract class _BillPaymentTransaction implements BillPaymentTransaction {
  const factory _BillPaymentTransaction({
    required final String id,
    required final String userId,
    required final String billType,
    required final double amount,
    required final String status,
    final DateTime? createdAt,
    final DateTime? completedAt,
    final String? providerRef,
    final String? token,
    final String? units,
    final String? message,
    final String? errorMessage,
    final String? phone,
    final String? meterNumber,
    final String? smartcard,
    final String? customerId,
    final Map<String, dynamic>? metadata,
  }) = _$BillPaymentTransactionImpl;

  factory _BillPaymentTransaction.fromJson(Map<String, dynamic> json) =
      _$BillPaymentTransactionImpl.fromJson;

  @override
  String get id;
  @override
  String get userId;
  @override
  String get billType;
  @override
  double get amount;
  @override
  String get status;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get completedAt;
  @override
  String? get providerRef;
  @override
  String? get token;
  @override
  String? get units;
  @override
  String? get message;
  @override
  String? get errorMessage; // Transaction-specific identifiers
  @override
  String? get phone;
  @override
  String? get meterNumber;
  @override
  String? get smartcard;
  @override
  String? get customerId;
  @override
  Map<String, dynamic>? get metadata;

  /// Create a copy of BillPaymentTransaction
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BillPaymentTransactionImplCopyWith<_$BillPaymentTransactionImpl>
  get copyWith => throw _privateConstructorUsedError;
}
