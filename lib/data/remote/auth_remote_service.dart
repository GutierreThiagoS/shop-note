import '../../domain/entities/app_user.dart';

/// Contrato do serviço remoto de autenticação e perfil.
///
/// Hoje o app usa `MockAuthRemoteService`, que guarda as contas no próprio
/// aparelho. Quando o backend real estiver disponível, use
/// `HttpAuthRemoteService` (já pronto) e troque o provider correspondente.
abstract class AuthRemoteService {
  /// Entra com e-mail e senha.
  Future<AppUser> login({required String email, required String password});

  /// Cria uma conta nova e já devolve o usuário autenticado.
  Future<AppUser> register({
    required ProfileData profile,
    required String password,
  });

  /// Atualiza nome, e-mail, telefone, empresa e cargo.
  Future<AppUser> updateProfile({
    required AppUser current,
    required ProfileData profile,
  });

  /// Troca a senha (confere a senha atual).
  Future<void> changePassword({
    required AppUser current,
    required String currentPassword,
    required String newPassword,
  });
}
