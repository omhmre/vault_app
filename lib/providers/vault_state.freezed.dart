// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

/// @nodoc
mixin _$VaultState {
  List<Entry> get entries => throw _privateConstructorUsedError;
  List<Category> get categories => throw _privateConstructorUsedError;
  bool get isLoading => throw _privateConstructorUsedError;
  bool get isUnlocked => throw _privateConstructorUsedError;
  Uint8List? get masterKey => throw _privateConstructorUsedError; // Solo en RAM
  bool get isBiometricsEnabled => throw _privateConstructorUsedError;
  String? get error => throw _privateConstructorUsedError;

  @JsonKey(ignore: true)
  $VaultStateCopyWith<VaultState> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $VaultStateCopyWith<$Res> {
  factory $VaultStateCopyWith(
          VaultState value, $Res Function(VaultState) then) =
      _$VaultStateCopyWithImpl<$Res, VaultState>;
  @useResult
  $Res call(
      {List<Entry> entries,
      List<Category> categories,
      bool isLoading,
      bool isUnlocked,
      Uint8List? masterKey,
      bool isBiometricsEnabled,
      String? error});
}

/// @nodoc
class _$VaultStateCopyWithImpl<$Res, $Val extends VaultState>
    implements $VaultStateCopyWith<$Res> {
  _$VaultStateCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? entries = null,
    Object? categories = null,
    Object? isLoading = null,
    Object? isUnlocked = null,
    Object? masterKey = freezed,
    Object? isBiometricsEnabled = null,
    Object? error = freezed,
  }) {
    return _then(_value.copyWith(
      entries: null == entries
          ? _value.entries
          : entries // ignore: cast_nullable_to_non_nullable
              as List<Entry>,
      categories: null == categories
          ? _value.categories
          : categories // ignore: cast_nullable_to_non_nullable
              as List<Category>,
      isLoading: null == isLoading
          ? _value.isLoading
          : isLoading // ignore: cast_nullable_to_non_nullable
              as bool,
      isUnlocked: null == isUnlocked
          ? _value.isUnlocked
          : isUnlocked // ignore: cast_nullable_to_non_nullable
              as bool,
      masterKey: freezed == masterKey
          ? _value.masterKey
          : masterKey // ignore: cast_nullable_to_non_nullable
              as Uint8List?,
      isBiometricsEnabled: null == isBiometricsEnabled
          ? _value.isBiometricsEnabled
          : isBiometricsEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as String?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$VaultStateImplCopyWith<$Res>
    implements $VaultStateCopyWith<$Res> {
  factory _$$VaultStateImplCopyWith(
          _$VaultStateImpl value, $Res Function(_$VaultStateImpl) then) =
      __$$VaultStateImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {List<Entry> entries,
      List<Category> categories,
      bool isLoading,
      bool isUnlocked,
      Uint8List? masterKey,
      bool isBiometricsEnabled,
      String? error});
}

/// @nodoc
class __$$VaultStateImplCopyWithImpl<$Res>
    extends _$VaultStateCopyWithImpl<$Res, _$VaultStateImpl>
    implements _$$VaultStateImplCopyWith<$Res> {
  __$$VaultStateImplCopyWithImpl(
      _$VaultStateImpl _value, $Res Function(_$VaultStateImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? entries = null,
    Object? categories = null,
    Object? isLoading = null,
    Object? isUnlocked = null,
    Object? masterKey = freezed,
    Object? isBiometricsEnabled = null,
    Object? error = freezed,
  }) {
    return _then(_$VaultStateImpl(
      entries: null == entries
          ? _value._entries
          : entries // ignore: cast_nullable_to_non_nullable
              as List<Entry>,
      categories: null == categories
          ? _value._categories
          : categories // ignore: cast_nullable_to_non_nullable
              as List<Category>,
      isLoading: null == isLoading
          ? _value.isLoading
          : isLoading // ignore: cast_nullable_to_non_nullable
              as bool,
      isUnlocked: null == isUnlocked
          ? _value.isUnlocked
          : isUnlocked // ignore: cast_nullable_to_non_nullable
              as bool,
      masterKey: freezed == masterKey
          ? _value.masterKey
          : masterKey // ignore: cast_nullable_to_non_nullable
              as Uint8List?,
      isBiometricsEnabled: null == isBiometricsEnabled
          ? _value.isBiometricsEnabled
          : isBiometricsEnabled // ignore: cast_nullable_to_non_nullable
              as bool,
      error: freezed == error
          ? _value.error
          : error // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// @nodoc

class _$VaultStateImpl implements _VaultState {
  const _$VaultStateImpl(
      {final List<Entry> entries = const [],
      final List<Category> categories = const [],
      this.isLoading = false,
      this.isUnlocked = false,
      this.masterKey,
      this.isBiometricsEnabled = false,
      this.error})
      : _entries = entries,
        _categories = categories;

  final List<Entry> _entries;
  @override
  @JsonKey()
  List<Entry> get entries {
    if (_entries is EqualUnmodifiableListView) return _entries;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_entries);
  }

  final List<Category> _categories;
  @override
  @JsonKey()
  List<Category> get categories {
    if (_categories is EqualUnmodifiableListView) return _categories;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_categories);
  }

  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool isUnlocked;
  @override
  final Uint8List? masterKey;
// Solo en RAM
  @override
  @JsonKey()
  final bool isBiometricsEnabled;
  @override
  final String? error;

  @override
  String toString() {
    return 'VaultState(entries: $entries, categories: $categories, isLoading: $isLoading, isUnlocked: $isUnlocked, masterKey: $masterKey, isBiometricsEnabled: $isBiometricsEnabled, error: $error)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$VaultStateImpl &&
            const DeepCollectionEquality().equals(other._entries, _entries) &&
            const DeepCollectionEquality()
                .equals(other._categories, _categories) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.isUnlocked, isUnlocked) ||
                other.isUnlocked == isUnlocked) &&
            const DeepCollectionEquality().equals(other.masterKey, masterKey) &&
            (identical(other.isBiometricsEnabled, isBiometricsEnabled) ||
                other.isBiometricsEnabled == isBiometricsEnabled) &&
            (identical(other.error, error) || other.error == error));
  }

  @override
  int get hashCode => Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_entries),
      const DeepCollectionEquality().hash(_categories),
      isLoading,
      isUnlocked,
      const DeepCollectionEquality().hash(masterKey),
      isBiometricsEnabled,
      error);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$VaultStateImplCopyWith<_$VaultStateImpl> get copyWith =>
      __$$VaultStateImplCopyWithImpl<_$VaultStateImpl>(this, _$identity);
}

abstract class _VaultState implements VaultState {
  const factory _VaultState(
      {final List<Entry> entries,
      final List<Category> categories,
      final bool isLoading,
      final bool isUnlocked,
      final Uint8List? masterKey,
      final bool isBiometricsEnabled,
      final String? error}) = _$VaultStateImpl;

  @override
  List<Entry> get entries;
  @override
  List<Category> get categories;
  @override
  bool get isLoading;
  @override
  bool get isUnlocked;
  @override
  Uint8List? get masterKey;
  @override // Solo en RAM
  bool get isBiometricsEnabled;
  @override
  String? get error;
  @override
  @JsonKey(ignore: true)
  _$$VaultStateImplCopyWith<_$VaultStateImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
