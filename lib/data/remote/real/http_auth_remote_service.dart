import '../../../domain/entities/app_user.dart';
import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../auth_remote_service.dart';

/// Implementação real de autenticação e perfil, usando [ApiClient]/Dio.
///
/// Pronta para uso: ajuste os caminhos em [ApiEndpoints] e o parse das
/// respostas abaixo conforme o contrato definitivo do backend, e troque
/// `authRemoteServiceProvider` em `lib/providers/providers.dart` para
/// retornar esta classe em vez de `MockAuthRemoteService`.
///
/// Formato esperado das respostas (JSON):
/// `{ "id", "name", "email", "phone", "companyName", "jobTitle", "token" }`
class HttpAuthRemoteService implements AuthRemoteService {
  HttpAuthRemoteService(this._apiClient);

  final ApiClient _apiClient;

  AppUser _parse(dynamic data, {String? fallbackToken}) {
    final map = Map<String, dynamic>.from(data as Map);
    if ((map['token'] == null || map['token'] == '') && fallbackToken != null) {
      map['token'] = fallbackToken;
    }
    final user = AppUser.fromJson(map);
    _apiClient.updateAuthToken(user.token);
    return user;
  }

  @override
  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.dio.post(
      ApiEndpoints.login,
      data: {'email': email, 'password': password},
    );
    return _parse(response.data);
  }

  @override
  Future<AppUser> register({
    required ProfileData profile,
    required String password,
  }) async {
    final response = await _apiClient.dio.post(
      ApiEndpoints.register,
      data: {...profile.toJson(), 'password': password},
    );
    return _parse(response.data);
  }

  @override
  Future<AppUser> updateProfile({
    required AppUser current,
    required ProfileData profile,
  }) async {
    _apiClient.updateAuthToken(current.token);
    final response = await _apiClient.dio.put(
      ApiEndpoints.me,
      data: profile.toJson(),
    );
    return _parse(response.data, fallbackToken: current.token);
  }

  @override
  Future<void> changePassword({
    required AppUser current,
    required String currentPassword,
    required String newPassword,
  }) async {
    _apiClient.updateAuthToken(current.token);
    await _apiClient.dio.post(
      ApiEndpoints.changePassword,
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }
}
