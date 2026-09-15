import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../remote/auth_remote_service.dart';

/// Sessão do usuário: faz login através do [AuthRemoteService] (mock hoje,
/// real quando ligado) e mantém a sessão persistida em [SharedPreferences]
/// para que o usuário não precise logar de novo a cada abertura do app.
class AuthRepository {
  AuthRepository({required AuthRemoteService authRemoteService})
    : _authRemoteService = authRemoteService;

  final AuthRemoteService _authRemoteService;

  static const _keyLoggedIn = 'auth_logged_in';
  static const _keyUserId = 'auth_user_id';
  static const _keyUserName = 'auth_user_name';
  static const _keyUserEmail = 'auth_user_email';
  static const _keyUserCompany = 'auth_user_company';
  static const _keyUserToken = 'auth_user_token';

  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final user = await _authRemoteService.login(
      username: username,
      password: password,
    );
    await _persistSession(user);
    return user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, false);
  }

  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_keyLoggedIn) ?? false;
    if (!loggedIn) return null;

    final id = prefs.getString(_keyUserId);
    final name = prefs.getString(_keyUserName);
    final email = prefs.getString(_keyUserEmail);
    final token = prefs.getString(_keyUserToken);
    if (id == null || name == null || email == null || token == null) {
      return null;
    }

    return AppUser(
      id: id,
      name: name,
      email: email,
      companyName: prefs.getString(_keyUserCompany),
      token: token,
    );
  }

  Future<void> _persistSession(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setString(_keyUserId, user.id);
    await prefs.setString(_keyUserName, user.name);
    await prefs.setString(_keyUserEmail, user.email);
    await prefs.setString(_keyUserToken, user.token);
    if (user.companyName != null) {
      await prefs.setString(_keyUserCompany, user.companyName!);
    }
  }
}
