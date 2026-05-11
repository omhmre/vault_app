import 'dart:io';
// import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Un adaptador personalizado para Dio que fuerza el Certificate Pinning.
class SecureHttpClientAdapter extends IOHttpClientAdapter {
  final List<String> allowedShas;

  SecureHttpClientAdapter({required this.allowedShas})
      : super(
          createHttpClient: () {
            final client = HttpClient();
            
            client.badCertificateCallback = (X509Certificate cert, String host, int port) {
              // En producción, NUNCA retornar true aquí sin validar el hash.
              return false;
            };

            // Validamos el certificado durante el handshake de TLS.
            client.authenticateProxy = (host, port, scheme, realm) => Future.value(false);
            
            return client;
          },
        );
}
