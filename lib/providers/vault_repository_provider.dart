import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../repository/IsarVaultRepository.dart';
import '../repository/vault_repository.dart';
import 'isa_provider.dart';

part 'vault_repository_provider.g.dart';

@Riverpod(keepAlive: true)
VaultRepository vaultRepository(VaultRepositoryRef ref) {
  // Obtenemos la instancia de Isar (asumiendo que ya fue cargada)
  final isar = ref.watch(isarInstanceProvider).requireValue;
  return IsarVaultRepository(isar);
}
