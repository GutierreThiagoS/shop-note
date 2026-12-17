import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../remote/auth_remote_service.dart';

/// Sessão do usuário: login, cadastro e edição de perfil através do
/// [AuthRemoteService] (mock hoje, real quando ligado). A sessão fica
/// salva em [SharedPreferences] para não precisar entrar de novo a cada
/// abertura do app.
class AuthRepository {
  AuthRepository({required AuthRemoteService authRemoteService})
    : _authRemoteService = authRemoteService;

  final AuthRemoteService _authRemoteService;

  static const _keyLoggedIn = 'auth_logged_in';
  static const _keyUserJson = 'auth_user_json';

  /// Marca que já existe (ou existiu) uma conta neste aparelho. Usado para
  /// decidir se a primeira tela é o cadastro ou o login.
  static const _keyHasAccount = 'auth_has_account';

  // Chaves da versão anterior (só leitura, para manter a sessão de quem
  // já estava logado).
  static const _legacyUserId = 'auth_user_id';
  static const _legacyUserName = 'auth_user_name';
  static const _legacyUserEmail = 'auth_user_email';
  static const _legacyUserCompany = 'auth_user_company';
  static const _legacyUserToken = 'auth_user_token';

  Future<bool> hasAccountOnDevice() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getBool(_keyHasAccount) ?? false) ||
        prefs.getString(_keyUserJson) != null ||
        prefs.getString(_legacyUserId) != null;
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final user = await _authRemoteService.login(
      email: email,
      password: password,
    );
    await _persistSession(user);
    return user;
  }

  Future<AppUser> register({
    required ProfileData profile,
    required String password,
  }) async {
    final user = await _authRemoteService.register(
      profile: profile,
      password: password,
    );
    await _persistSession(user);
    return user;
  }

  Future<AppUser> updateProfile({
    required AppUser current,
    required ProfileData profile,
  }) async {
    final user = await _authRemoteService.updateProfile(
      current: current,
      profile: profile,
    );
    await _persistSession(user);
    return user;
  }

  Future<void> changePassword({
    required AppUser current,
    required String currentPassword,
    required String newPassword,
  }) {
    return _authRemoteService.changePassword(
      current: current,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, false);
  }

  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_keyLoggedIn) ?? false;
    if (!loggedIn) return null;

    final raw = prefs.getString(_keyUserJson);
    if (raw != null) {
      try {
        return AppUser.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {}
    }

    // Sessão salva pela versão anterior do app.
    final id = prefs.getString(_legacyUserId);
    final name = prefs.getString(_legacyUserName);
    final email = prefs.getString(_legacyUserEmail);
    final token = prefs.getString(_legacyUserToken);
    if (id == null || name == null || email == null || token == null) {
      return null;
    }
    return AppUser(
      id: id,
      name: name,
      email: email,
      companyName: prefs.getString(_legacyUserCompany),
      token: token,
    );
  }

  Future<void> _persistSession(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setBool(_keyHasAccount, true);
    await prefs.setString(_keyUserJson, jsonEncode(user.toJson()));
  }
}
