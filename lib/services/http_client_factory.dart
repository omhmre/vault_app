import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

class HttpClientFactory {
  // Estrategia de Backup Pinning (OWASP Best Practice)
  static const List<String> _allowedPins = [
    "47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=", // Hash actual
    "backup_hash_aqui_para_cuando_se_renueve_el_cert=" // Hash de respaldo
  ];

  static const bool isDevEnv = true; // En un entorno real vendría de .env o config

  static Dio createSecureClient(String baseUrl) {
    final dio = Dio(BaseOptions(baseUrl: baseUrl));

    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.badCertificateCallback = (X509Certificate cert, String host, int port) {
          // Extraemos el hash del certificado que presenta el servidor
          final bytes = cert.der;
          final hash = sha256.convert(bytes).bytes;
          final base64Hash = base64.encode(hash);

          // Comparamos con nuestros pines locales
          if (_allowedPins.contains(base64Hash)) {
            return true; // Certificado válido y pineado
          }
          
          // Log de seguridad (esto alertaría de un ataque MitM)
          print("ALERTA DE SEGURIDAD: Pinning mismatch! Recibido: $base64Hash");
          return false; // Bloquear conexión
        };
        return client;
      },
    );

    // Middleware de Seguridad Adicional (Detección de Proxy)
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        // Detectar si hay un proxy configurado en el sistema
        String? proxy = await _getSystemProxy(); 
        if (proxy != null && !isDevEnv) {
          return handler.reject(
            DioException(
              requestOptions: options,
              error: "Conexión insegura detectada (Proxy)",
            ),
          );
        }
        return handler.next(options);
      },
    ));

    return dio;
  }

  // Simulación de detección de proxy del sistema
  static Future<String?> _getSystemProxy() async {
    // En una implementación real, se podría intentar detectar configuración 
    // de red o consultar variables de entorno HTTP_PROXY
    return null; 
  }
}
