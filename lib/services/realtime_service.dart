import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../providers/settings_provider.dart';
import '../providers/vault_notifier.dart';

part 'realtime_service.g.dart';

@riverpod
class RealTimeNotifier extends _$RealTimeNotifier {
  WebSocketChannel? _channel;

  @override
  void build() {
    // No devolvemos nada, solo gestionamos el ciclo de vida
    ref.onDispose(() => _channel?.sink.close());
  }

  void connect(String token) {
    final settings = ref.read(settingsProvider);
    final uri = Uri.parse(settings.wsUrl);
    
    // Pasamos el token en los protocolos o como query param para auth
    _channel = WebSocketChannel.connect(
      uri,
      protocols: ['Bearer', token],
    );

    _channel!.stream.listen((message) {
      final data = jsonDecode(message);
      if (data['type'] == 'sync_needed') {
        // Disparamos el sync a través del notifier para que use la masterKey
        ref.read(vaultNotifierProvider.notifier).synchronize();
      }
    }, onDone: () {
      // Reconexión exponencial si se cae
      _reconnect(token);
    });
  }

  void _reconnect(String token) {
     Future.delayed(const Duration(seconds: 5), () => connect(token));
  }
}
