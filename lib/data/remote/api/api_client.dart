import 'package:dio/dio.dart';

import 'endpoints.dart';

/// Cliente HTTP central, já configurado com timeouts e um interceptor de
/// autenticação. Fica pronto para uso assim que o serviço real for ligado —
/// nenhuma outra parte do app precisa saber que ele existe além das
/// implementações em `lib/data/remote/real/`.
class ApiClient {
  ApiClient({String? authToken}) : _authToken = authToken {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_authToken != null && _authToken!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_authToken';
          }
          handler.next(options);
        },
      ),
    );
  }

  late final Dio _dio;
  String? _authToken;

  void updateAuthToken(String? token) {
    _authToken = token;
  }

  Dio get dio => _dio;
}
