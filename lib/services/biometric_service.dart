import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_ios/local_auth_ios.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> canAuthenticate() async {
    final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
    final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
    return canAuthenticate;
  }

  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Desbloquea tu Vault para acceder a tus llaves',
        persistAcrossBackgrounding: true,
        biometricOnly: false, // false = permite Windows Hello PIN como fallback
        authMessages: const [
          AndroidAuthMessages(signInTitle: 'Autenticación Requerida'),
          IOSAuthMessages(cancelButton: 'Cancelar'),
        ],
      );
    } catch (e) {
      return false;
    }
  }
}
