/// Usuário do app. Só nome e e-mail são obrigatórios; empresa, telefone e
/// cargo são opcionais e podem ser editados a qualquer momento na tela
/// "Meu perfil".
class AppUser {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? companyName;
  final String? jobTitle;
  final String token;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.companyName,
    this.jobTitle,
    required this.token,
  });

  /// Primeiro nome, para saudações ("Olá, Gutierre!").
  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  /// Iniciais para o avatar (até 2 letras).
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Linha de apoio abaixo do nome: "Cargo · Empresa", ou o e-mail.
  String get subtitle {
    final parts = [
      if (jobTitle?.trim().isNotEmpty == true) jobTitle!.trim(),
      if (companyName?.trim().isNotEmpty == true) companyName!.trim(),
    ];
    return parts.isEmpty ? email : parts.join(' · ');
  }

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? companyName,
    String? jobTitle,
    String? token,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      companyName: companyName ?? this.companyName,
      jobTitle: jobTitle ?? this.jobTitle,
      token: token ?? this.token,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'companyName': companyName,
    'jobTitle': jobTitle,
    'token': token,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    String? opt(String key) {
      final v = json[key];
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    return AppUser(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: opt('phone'),
      companyName: opt('companyName'),
      jobTitle: opt('jobTitle'),
      token: json['token'] as String? ?? '',
    );
  }
}

/// Dados preenchidos no cadastro / edição de perfil.
class ProfileData {
  const ProfileData({
    required this.name,
    required this.email,
    this.phone,
    this.companyName,
    this.jobTitle,
  });

  final String name;
  final String email;
  final String? phone;
  final String? companyName;
  final String? jobTitle;

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'companyName': companyName,
    'jobTitle': jobTitle,
  };
}
