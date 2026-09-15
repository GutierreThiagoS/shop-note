import '../../domain/entities/app_user.dart';

/// Contrato do serviço remoto de autenticação.
///
/// Hoje o app usa `MockAuthRemoteService` (aceita qualquer usuário/senha
/// não vazios). Quando o backend real estiver disponível, implemente esta
/// interface usando `ApiClient` e troque o provider correspondente.
abstract class AuthRemoteService {
  Future<AppUser> login({required String username, required String password});
}
