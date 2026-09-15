/// Usuário autenticado (mock). Quando o serviço real for ligado, este objeto
/// deve ser preenchido com os dados retornados pelo endpoint de login.
class AppUser {
  final String id;
  final String name;
  final String email;
  final String? companyName;
  final String token;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.companyName,
    required this.token,
  });
}
