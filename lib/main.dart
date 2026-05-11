import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/widgets/fields/field_registry.dart';
import 'providers/vault_notifier.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/login_screen.dart';
import 'package:vault_app/providers/isa_provider.dart';
import 'core/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupFieldRegistry();
  
  final container = ProviderContainer();
  // Inicializamos Isar antes de levantar la UI
  await container.read(isarInstanceProvider.future);

  runApp(UncontrolledProviderScope(
    container: container,
    child: const VaultApp(),
  ));
}

class VaultApp extends ConsumerWidget {
  const VaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vaultState = ref.watch(vaultNotifierProvider);

    return MaterialApp(
      title: 'Vault App',
      debugShowCheckedModeBanner: false,
      theme: VaultTheme.darkTheme,
      // Si el vault no está desbloqueado, mostramos login
      home: vaultState.isUnlocked 
          ? const HomeScreen() 
          : const LoginScreen(),
    );
  }
}
