import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_user.dart';
import '../../providers/providers.dart';
import '../../services/sync/background_sync_manager.dart';

class AuthState {
  final bool isLoading;
  final AppUser? user;
  final String? errorMessage;

  /// Já existe conta neste aparelho? Se não, a primeira tela é o cadastro.
  final bool hasAccount;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.errorMessage,
    this.hasAccount = false,
  });

  bool get isLoggedIn => user != null;

  AuthState copyWith({
    bool? isLoading,
    AppUser? user,
    String? errorMessage,
    bool? hasAccount,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      errorMessage: errorMessage,
      hasAccount: hasAccount ?? this.hasAccount,
    );
  }
}

/// Controla o estado de autenticação do app: restaura a sessão salva, faz
/// cadastro, login, logout e edição de perfil, e dispara a primeira
/// sincronização + o agendamento da sincronização periódica ao entrar.
class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ref) : super(const AuthState(isLoading: true)) {
    _restoreSession();
  }

  final Ref _ref;

  Future<void> _restoreSession() async {
    final repo = _ref.read(authRepositoryProvider);
    final user = await repo.restoreSession();
    final hasAccount = await repo.hasAccountOnDevice();
    state = AuthState(user: user, hasAccount: hasAccount || user != null);
    if (user != null) {
      await BackgroundSyncManager.registerHourlySync();
    }
  }

  String _cleanError(Object e) =>
      e.toString().replaceFirst('Exception: ', '');

  Future<void> _afterSignIn() async {
    // Sincronização inicial (dados mockados hoje, serviço real no futuro)
    // e agendamento da sincronização periódica de 1h em 1h.
    unawaited(_ref.read(catalogRepositoryProvider).syncNow());
    unawaited(_ref.read(notificationServiceProvider).requestPermission());
    await BackgroundSyncManager.registerHourlySync();
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, errorMessage: '');
    try {
      final user = await _ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      state = AuthState(user: user, hasAccount: true);
      await _afterSignIn();
    } catch (e) {
      state = AuthState(errorMessage: _cleanError(e), hasAccount: state.hasAccount);
    }
  }

  Future<void> register({
    required ProfileData profile,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: '');
    try {
      final user = await _ref
          .read(authRepositoryProvider)
          .register(profile: profile, password: password);
      state = AuthState(user: user, hasAccount: true);
      await _afterSignIn();
    } catch (e) {
      state = AuthState(errorMessage: _cleanError(e), hasAccount: state.hasAccount);
    }
  }

  /// Atualiza os dados do perfil. Devolve a mensagem de erro, ou `null` se
  /// deu certo.
  Future<String?> updateProfile(ProfileData profile) async {
    final current = state.user;
    if (current == null) return 'Você não está logado.';
    try {
      final user = await _ref
          .read(authRepositoryProvider)
          .updateProfile(current: current, profile: profile);
      state = state.copyWith(user: user);
      return null;
    } catch (e) {
      return _cleanError(e);
    }
  }

  /// Troca a senha. Devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = state.user;
    if (current == null) return 'Você não está logado.';
    try {
      await _ref
          .read(authRepositoryProvider)
          .changePassword(
            current: current,
            currentPassword: currentPassword,
            newPassword: newPassword,
          );
      return null;
    } catch (e) {
      return _cleanError(e);
    }
  }

  /// Limpa a mensagem de erro (ao trocar entre login e cadastro).
  void clearError() {
    if (state.errorMessage?.isNotEmpty == true) state = state.copyWith();
  }

  Future<void> logout() async {
    await _ref.read(authRepositoryProvider).logout();
    await BackgroundSyncManager.cancelHourlySync();
    state = const AuthState(hasAccount: true);
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
      return AuthController(ref);
    });
