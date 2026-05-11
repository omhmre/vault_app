import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'sync_service.dart';
import 'http_client_factory.dart';
import '../providers/vault_repository_provider.dart';
import '../providers/settings_provider.dart';

part 'sync_service_provider.g.dart';

@riverpod
SyncService syncService(SyncServiceRef ref) {
  final settings = ref.watch(settingsProvider);
  final dio = HttpClientFactory.createSecureClient(settings.apiUrl);
  final repo = ref.watch(vaultRepositoryProvider);
  return SyncService(dio, repo);
}
