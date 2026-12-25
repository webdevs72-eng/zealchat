// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bill_provider_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

PaymentApiConfig _$PaymentApiConfigFromJson(Map<String, dynamic> json) {
  return _PaymentApiConfig.fromJson(json);
}

/// @nodoc
mixin _$PaymentApiConfig {
  String get provider => throw _privateConstructorUsedError;
  bool get isEnabled => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  String get environment => throw _privateConstructorUsedError;
  String get apiKey => throw _privateConstructorUsedError;
  String? get secretKey => throw _privateConstructorUsedError;
  String? get publicKey => throw _privateConstructorUsedError;
  String get sandboxBaseUrl => throw _privateConstructorUsedError;
  String get productionBaseUrl => throw _privateConstructorUsedError;
  DateTime? get lastTested => throw _privateConstructorUsedError;
  bool? get testPassed => throw _privateConstructorUsedError;
  String? get testMessage => throw _privateConstructorUsedError;

  /// Serializes this PaymentApiConfig to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of PaymentApiConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PaymentApiConfigCopyWith<PaymentApiConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PaymentApiConfigCopyWith<$Res> {
  factory $PaymentApiConfigCopyWith(
    PaymentApiConfig value,
    $Res Function(PaymentApiConfig) then,
  ) = _$PaymentApiConfigCopyWithImpl<$Res, PaymentApiConfig>;
  @useResult
  $Res call({
    String provider,
    bool isEnabled,
    bool isActive,
    String environment,
    String apiKey,
    String? secretKey,
    String? publicKey,
    String sandboxBaseUrl,
    String productionBaseUrl,
    DateTime? lastTested,
    bool? testPassed,
    String? testMessage,
  });
}

/// @nodoc
class _$PaymentApiConfigCopyWithImpl<$Res, $Val extends PaymentApiConfig>
    implements $PaymentApiConfigCopyWith<$Res> {
  _$PaymentApiConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of PaymentApiConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? provider = null,
    Object? isEnabled = null,
    Object? isActive = null,
    Object? environment = null,
    Object? apiKey = null,
    Object? secretKey = freezed,
    Object? publicKey = freezed,
    Object? sandboxBaseUrl = null,
    Object? productionBaseUrl = null,
    Object? lastTested = freezed,
    Object? testPassed = freezed,
    Object? testMessage = freezed,
  }) {
    return _then(
      _value.copyWith(
            provider: null == provider
                ? _value.provider
                : provider // ignore: cast_nullable_to_non_nullable
                      as String,
            isEnabled: null == isEnabled
                ? _value.isEnabled
                : isEnabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            environment: null == environment
                ? _value.environment
                : environment // ignore: cast_nullable_to_non_nullable
                      as String,
            apiKey: null == apiKey
                ? _value.apiKey
                : apiKey // ignore: cast_nullable_to_non_nullable
                      as String,
            secretKey: freezed == secretKey
                ? _value.secretKey
                : secretKey // ignore: cast_nullable_to_non_nullable
                      as String?,
            publicKey: freezed == publicKey
                ? _value.publicKey
                : publicKey // ignore: cast_nullable_to_non_nullable
                      as String?,
            sandboxBaseUrl: null == sandboxBaseUrl
                ? _value.sandboxBaseUrl
                : sandboxBaseUrl // ignore: cast_nullable_to_non_nullable
                      as String,
            productionBaseUrl: null == productionBaseUrl
                ? _value.productionBaseUrl
                : productionBaseUrl // ignore: cast_nullable_to_non_nullable
                      as String,
            lastTested: freezed == lastTested
                ? _value.lastTested
                : lastTested // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            testPassed: freezed == testPassed
                ? _value.testPassed
                : testPassed // ignore: cast_nullable_to_non_nullable
                      as bool?,
            testMessage: freezed == testMessage
                ? _value.testMessage
                : testMessage // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$PaymentApiConfigImplCopyWith<$Res>
    implements $PaymentApiConfigCopyWith<$Res> {
  factory _$$PaymentApiConfigImplCopyWith(
    _$PaymentApiConfigImpl value,
    $Res Function(_$PaymentApiConfigImpl) then,
  ) = __$$PaymentApiConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String provider,
    bool isEnabled,
    bool isActive,
    String environment,
    String apiKey,
    String? secretKey,
    String? publicKey,
    String sandboxBaseUrl,
    String productionBaseUrl,
    DateTime? lastTested,
    bool? testPassed,
    String? testMessage,
  });
}

/// @nodoc
class __$$PaymentApiConfigImplCopyWithImpl<$Res>
    extends _$PaymentApiConfigCopyWithImpl<$Res, _$PaymentApiConfigImpl>
    implements _$$PaymentApiConfigImplCopyWith<$Res> {
  __$$PaymentApiConfigImplCopyWithImpl(
    _$PaymentApiConfigImpl _value,
    $Res Function(_$PaymentApiConfigImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of PaymentApiConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? provider = null,
    Object? isEnabled = null,
    Object? isActive = null,
    Object? environment = null,
    Object? apiKey = null,
    Object? secretKey = freezed,
    Object? publicKey = freezed,
    Object? sandboxBaseUrl = null,
    Object? productionBaseUrl = null,
    Object? lastTested = freezed,
    Object? testPassed = freezed,
    Object? testMessage = freezed,
  }) {
    return _then(
      _$PaymentApiConfigImpl(
        provider: null == provider
            ? _value.provider
            : provider // ignore: cast_nullable_to_non_nullable
                  as String,
        isEnabled: null == isEnabled
            ? _value.isEnabled
            : isEnabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        environment: null == environment
            ? _value.environment
            : environment // ignore: cast_nullable_to_non_nullable
                  as String,
        apiKey: null == apiKey
            ? _value.apiKey
            : apiKey // ignore: cast_nullable_to_non_nullable
                  as String,
        secretKey: freezed == secretKey
            ? _value.secretKey
            : secretKey // ignore: cast_nullable_to_non_nullable
                  as String?,
        publicKey: freezed == publicKey
            ? _value.publicKey
            : publicKey // ignore: cast_nullable_to_non_nullable
                  as String?,
        sandboxBaseUrl: null == sandboxBaseUrl
            ? _value.sandboxBaseUrl
            : sandboxBaseUrl // ignore: cast_nullable_to_non_nullable
                  as String,
        productionBaseUrl: null == productionBaseUrl
            ? _value.productionBaseUrl
            : productionBaseUrl // ignore: cast_nullable_to_non_nullable
                  as String,
        lastTested: freezed == lastTested
            ? _value.lastTested
            : lastTested // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        testPassed: freezed == testPassed
            ? _value.testPassed
            : testPassed // ignore: cast_nullable_to_non_nullable
                  as bool?,
        testMessage: freezed == testMessage
            ? _value.testMessage
            : testMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$PaymentApiConfigImpl implements _PaymentApiConfig {
  const _$PaymentApiConfigImpl({
    required this.provider,
    required this.isEnabled,
    required this.isActive,
    required this.environment,
    required this.apiKey,
    this.secretKey,
    this.publicKey,
    required this.sandboxBaseUrl,
    required this.productionBaseUrl,
    this.lastTested,
    this.testPassed,
    this.testMessage,
  });

  factory _$PaymentApiConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$PaymentApiConfigImplFromJson(json);

  @override
  final String provider;
  @override
  final bool isEnabled;
  @override
  final bool isActive;
  @override
  final String environment;
  @override
  final String apiKey;
  @override
  final String? secretKey;
  @override
  final String? publicKey;
  @override
  final String sandboxBaseUrl;
  @override
  final String productionBaseUrl;
  @override
  final DateTime? lastTested;
  @override
  final bool? testPassed;
  @override
  final String? testMessage;

  @override
  String toString() {
    return 'PaymentApiConfig(provider: $provider, isEnabled: $isEnabled, isActive: $isActive, environment: $environment, apiKey: $apiKey, secretKey: $secretKey, publicKey: $publicKey, sandboxBaseUrl: $sandboxBaseUrl, productionBaseUrl: $productionBaseUrl, lastTested: $lastTested, testPassed: $testPassed, testMessage: $testMessage)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PaymentApiConfigImpl &&
            (identical(other.provider, provider) ||
                other.provider == provider) &&
            (identical(other.isEnabled, isEnabled) ||
                other.isEnabled == isEnabled) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.environment, environment) ||
                other.environment == environment) &&
            (identical(other.apiKey, apiKey) || other.apiKey == apiKey) &&
            (identical(other.secretKey, secretKey) ||
                other.secretKey == secretKey) &&
            (identical(other.publicKey, publicKey) ||
                other.publicKey == publicKey) &&
            (identical(other.sandboxBaseUrl, sandboxBaseUrl) ||
                other.sandboxBaseUrl == sandboxBaseUrl) &&
            (identical(other.productionBaseUrl, productionBaseUrl) ||
                other.productionBaseUrl == productionBaseUrl) &&
            (identical(other.lastTested, lastTested) ||
                other.lastTested == lastTested) &&
            (identical(other.testPassed, testPassed) ||
                other.testPassed == testPassed) &&
            (identical(other.testMessage, testMessage) ||
                other.testMessage == testMessage));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    provider,
    isEnabled,
    isActive,
    environment,
    apiKey,
    secretKey,
    publicKey,
    sandboxBaseUrl,
    productionBaseUrl,
    lastTested,
    testPassed,
    testMessage,
  );

  /// Create a copy of PaymentApiConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PaymentApiConfigImplCopyWith<_$PaymentApiConfigImpl> get copyWith =>
      __$$PaymentApiConfigImplCopyWithImpl<_$PaymentApiConfigImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$PaymentApiConfigImplToJson(this);
  }
}

abstract class _PaymentApiConfig implements PaymentApiConfig {
  const factory _PaymentApiConfig({
    required final String provider,
    required final bool isEnabled,
    required final bool isActive,
    required final String environment,
    required final String apiKey,
    final String? secretKey,
    final String? publicKey,
    required final String sandboxBaseUrl,
    required final String productionBaseUrl,
    final DateTime? lastTested,
    final bool? testPassed,
    final String? testMessage,
  }) = _$PaymentApiConfigImpl;

  factory _PaymentApiConfig.fromJson(Map<String, dynamic> json) =
      _$PaymentApiConfigImpl.fromJson;

  @override
  String get provider;
  @override
  bool get isEnabled;
  @override
  bool get isActive;
  @override
  String get environment;
  @override
  String get apiKey;
  @override
  String? get secretKey;
  @override
  String? get publicKey;
  @override
  String get sandboxBaseUrl;
  @override
  String get productionBaseUrl;
  @override
  DateTime? get lastTested;
  @override
  bool? get testPassed;
  @override
  String? get testMessage;

  /// Create a copy of PaymentApiConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PaymentApiConfigImplCopyWith<_$PaymentApiConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
