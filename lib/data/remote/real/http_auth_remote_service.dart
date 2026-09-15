import '../../../domain/entities/app_user.dart';
import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../auth_remote_service.dart';

/// Implementação real de autenticação, usando [ApiClient]/Dio.
///
/// Pronta para uso: ajuste [ApiEndpoints.login] e o parse da resposta
/// abaixo conforme o contrato definitivo do backend, e troque
/// `authRemoteServiceProvider` em `lib/providers/providers.dart` para
/// retornar esta classe em vez de [MockAuthRemoteService].
class HttpAuthRemoteService implements AuthRemoteService {
  HttpAuthRemoteService(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final response = await _apiClient.dio.post(
      ApiEndpoints.login,
      data: {'username': username, 'password': password},
    );

    final data = response.data as Map<String, dynamic>;
    return AppUser(
      id: data['id'].toString(),
      name: data['name'] as String,
      email: data['email'] as String,
      companyName: data['companyName'] as String?,
      token: data['token'] as String,
    );
  }
}
