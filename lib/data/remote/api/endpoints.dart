/// URL base e caminhos da API real. Ajuste [baseUrl] e os caminhos abaixo
/// conforme o backend definitivo do cliente.
class ApiEndpoints {
  ApiEndpoints._();

  /// TODO: substituir pela URL real do backend antes de ligar o serviço.
  static const String baseUrl = 'https://api.exemplo.com.br/v1';

  static const String login = '/auth/login';
  static const String register = '/auth/register';

  /// Perfil do usuário logado (GET para ler, PUT para atualizar).
  static const String me = '/me';
  static const String changePassword = '/me/password';

  static const String categories = '/catalog/categories';
  static const String products = '/catalog/products';
}
