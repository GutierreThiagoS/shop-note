/// URL base e caminhos da API real. Ajuste [baseUrl] e os caminhos abaixo
/// conforme o backend definitivo do cliente.
class ApiEndpoints {
  ApiEndpoints._();

  /// TODO: substituir pela URL real do backend antes de ligar o serviço.
  static const String baseUrl = 'https://api.exemplo.com.br/v1';

  static const String login = '/auth/login';
  static const String groups = '/catalog/groups';
  static const String subgroups = '/catalog/subgroups';
  static const String products = '/catalog/products';
}
