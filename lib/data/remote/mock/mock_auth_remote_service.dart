import 'package:uuid/uuid.dart';

import '../../../domain/entities/app_user.dart';
import '../auth_remote_service.dart';

/// Implementação mockada de autenticação: aceita qualquer usuário/senha
/// não vazios e devolve um usuário fake com um token fake.
///
/// Isto é o que está ativo por padrão hoje. Quando o backend estiver
/// disponível, troque o provider `authRemoteServiceProvider` em
/// `lib/providers/providers.dart` para usar uma implementação real baseada
/// em `ApiClient`.
class MockAuthRemoteService implements AuthRemoteService {
  static const _uuid = Uuid();

  @override
  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    if (username.trim().isEmpty || password.trim().isEmpty) {
      throw Exception('Usuário e senha são obrigatórios.');
    }

    return AppUser(
      id: _uuid.v4(),
      name: username.trim(),
      email: '${username.trim().toLowerCase()}@exemplo.com.br',
      companyName: 'J. Sleiman (demo)',
      token: 'mock-token-${_uuid.v4()}',
    );
  }
}
