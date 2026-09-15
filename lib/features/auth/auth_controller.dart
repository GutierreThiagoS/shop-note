import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_user.dart';
import '../../providers/providers.dart';
import '../../services/sync/background_sync_manager.dart';

class AuthState {
  final bool isLoading;
  final AppUser? user;
  final String? errorMessage;

  const AuthState({this.isLoading = false, this.user, this.errorMessage});

  bool get isLoggedIn => user != null;

  AuthState copyWith({bool? isLoading, AppUser? user, String? errorMessage}) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

/// Controla o estado de autenticação (mock) do app: restaura sessão salva,
/// faz login/logout e dispara a primeira sincronização + o agendamento da
/// sincronização periódica em segundo plano assim que o usuário entra.
class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ref) : super(const AuthState(isLoading: true)) {
    _restoreSession();
  }

  final Ref _ref;

  Future<void> _restoreSession() async {
    final user = await _ref.read(authRepositoryProvider).restoreSession();
    state = AuthState(user: user);
    if (user != null) {
      await BackgroundSyncManager.registerHourlySync();
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: '');
    try {
      final user = await _ref.read(authRepositoryProvider).login(
        username: username,
        password: password,
      );
      state = AuthState(user: user);

      // Sincronização inicial (dados mockados hoje, serviço real no
      // futuro) e agendamento da sincronização periódica de 1h em 1h.
      unawaited(_ref.read(catalogRepositoryProvider).syncNow());
      unawaited(_ref.read(notificationServiceProvider).requestPermission());
      await BackgroundSyncManager.registerHourlySync();
    } catch (e) {
      state = AuthState(errorMessage: 'Não foi possível entrar: $e');
    }
  }

  Future<void> logout() async {
    await _ref.read(authRepositoryProvider).logout();
    await BackgroundSyncManager.cancelHourlySync();
    state = const AuthState();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
      return AuthController(ref);
    });
