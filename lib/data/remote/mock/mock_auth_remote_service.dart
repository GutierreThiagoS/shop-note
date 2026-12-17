import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/app_user.dart';
import '../auth_remote_service.dart';

/// Implementação mockada de autenticação: enquanto não existe backend, as
/// contas criadas no cadastro ficam guardadas no próprio aparelho
/// (SharedPreferences), com a senha protegida por hash + salt.
///
/// Quando o backend estiver disponível, troque `authRemoteServiceProvider`
/// em `lib/providers/providers.dart` para `HttpAuthRemoteService`.
class MockAuthRemoteService implements AuthRemoteService {
  static const _uuid = Uuid();
  static const _accountsKey = 'mock_auth_accounts';

  // ---- "Banco" local de contas --------------------------------------------

  Future<Map<String, dynamic>> _loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAccounts(Map<String, dynamic> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  String _key(String email) => email.trim().toLowerCase();

  String _newSalt() {
    final rnd = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => rnd.nextInt(256)));
  }

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  Future<void> _fakeLatency() =>
      Future.delayed(const Duration(milliseconds: 400));

  // ---- AuthRemoteService --------------------------------------------------

  @override
  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    await _fakeLatency();
    final accounts = await _loadAccounts();
    final account = accounts[_key(email)] as Map<String, dynamic>?;
    if (account == null) {
      throw Exception('Não existe conta com este e-mail.');
    }
    final salt = account['salt'] as String;
    if (_hash(password, salt) != account['hash']) {
      throw Exception('Senha incorreta.');
    }
    final user = AppUser.fromJson(
      Map<String, dynamic>.from(account['user'] as Map),
    );
    return user.copyWith(token: 'mock-token-${_uuid.v4()}');
  }

  @override
  Future<AppUser> register({
    required ProfileData profile,
    required String password,
  }) async {
    await _fakeLatency();
    final accounts = await _loadAccounts();
    final key = _key(profile.email);
    if (accounts.containsKey(key)) {
      throw Exception('Já existe uma conta com este e-mail.');
    }
    final user = AppUser(
      id: _uuid.v4(),
      name: profile.name,
      email: profile.email.trim(),
      phone: profile.phone,
      companyName: profile.companyName,
      jobTitle: profile.jobTitle,
      token: 'mock-token-${_uuid.v4()}',
    );
    final salt = _newSalt();
    accounts[key] = {
      'user': user.toJson()..remove('token'),
      'salt': salt,
      'hash': _hash(password, salt),
    };
    await _saveAccounts(accounts);
    return user;
  }

  @override
  Future<AppUser> updateProfile({
    required AppUser current,
    required ProfileData profile,
  }) async {
    await _fakeLatency();
    final accounts = await _loadAccounts();
    final oldKey = _key(current.email);
    final newKey = _key(profile.email);
    if (newKey != oldKey && accounts.containsKey(newKey)) {
      throw Exception('Já existe outra conta com este e-mail.');
    }

    final updated = AppUser(
      id: current.id,
      name: profile.name,
      email: profile.email.trim(),
      phone: profile.phone,
      companyName: profile.companyName,
      jobTitle: profile.jobTitle,
      token: current.token,
    );

    final account = Map<String, dynamic>.from(
      (accounts.remove(oldKey) as Map?) ?? const {},
    );
    if (account.isEmpty) {
      // Sessão antiga (de antes do cadastro existir): cria a conta agora,
      // sem senha definida — o usuário pode definir em "Alterar senha".
      account['salt'] = _newSalt();
      account['hash'] = '';
    }
    account['user'] = updated.toJson()..remove('token');
    accounts[newKey] = account;
    await _saveAccounts(accounts);
    return updated;
  }

  @override
  Future<void> changePassword({
    required AppUser current,
    required String currentPassword,
    required String newPassword,
  }) async {
    await _fakeLatency();
    final accounts = await _loadAccounts();
    final key = _key(current.email);
    final account = Map<String, dynamic>.from(
      (accounts[key] as Map?) ??
          {'user': current.toJson()..remove('token'), 'hash': ''},
    );
    final salt = (account['salt'] as String?) ?? _newSalt();
    final hasPassword = (account['hash'] as String?)?.isNotEmpty == true;
    if (hasPassword && _hash(currentPassword, salt) != account['hash']) {
      throw Exception('A senha atual está incorreta.');
    }
    final newSalt = _newSalt();
    account['salt'] = newSalt;
    account['hash'] = _hash(newPassword, newSalt);
    accounts[key] = account;
    await _saveAccounts(accounts);
  }
}
