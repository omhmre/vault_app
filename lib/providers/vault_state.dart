import 'dart:typed_data';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../models/entry.dart';
import '../models/category.dart';

part 'vault_state.freezed.dart';

@freezed
class VaultState with _$VaultState {
  const factory VaultState({
    @Default([]) List<Entry> entries,
    @Default([]) List<Category> categories,
    @Default(false) bool isLoading,
    @Default(false) bool isUnlocked,
    Uint8List? masterKey, // Solo en RAM
    @Default(false) bool isBiometricsEnabled,
    String? error,
  }) = _VaultState;
}
