import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/profile_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/cart/cart_screen.dart';
import '../../features/catalog/add_product_screen.dart';
import '../../features/catalog/catalog_screen.dart';
import '../../features/catalog/edit_product_appearance_screen.dart';
import '../../features/catalog/edit_product_screen.dart';
import '../../features/catalog/product_detail_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/lists/shopping_list_screen.dart';
import '../../features/orders/order_history_screen.dart';
import '../../features/reminders/reminder_detail_screen.dart';
import '../../features/reminders/reminders_screen.dart';
import '../../features/settings/appearance_screen.dart';
import '../../features/settings/backup_screen.dart';
import '../../features/settings/notification_settings_screen.dart';
import 'main_shell.dart';

/// Notifica o [GoRouter] quando o estado de autenticação muda, para que o
/// `redirect` seja reavaliado (login <-> área logada).
class _AuthRouterRefreshNotifier extends ChangeNotifier {
  _AuthRouterRefreshNotifier(this._ref) {
    _ref.listen(authControllerProvider, (previous, next) {
      notifyListeners();
    });
  }

  final Ref _ref;
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    // Tela neutra de abertura enquanto a sessão é restaurada; o redirect
    // abaixo decide para onde ir (Início, login ou primeiro cadastro).
    initialLocation: '/start',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;
      final onAuthPage = location == '/login' || location == '/register';

      if (authState.isLoading) return null;

      if (!authState.isLoggedIn) {
        if (onAuthPage) return null;
        // Primeira vez no aparelho (nenhuma conta): vai direto ao cadastro.
        return authState.hasAccount ? '/login' : '/register';
      }
      if (onAuthPage || location == '/start') return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/start',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/backup',
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      // Tela cheia (fora da navegação inferior), aberta com
      // `context.push('/appearance')`.
      GoRoute(
        path: '/appearance',
        builder: (context, state) => const AppearanceScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'list/:id',
                    builder: (context, state) => ShoppingListScreen(
                      listId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/catalog',
                builder: (context, state) => const CatalogScreen(),
                routes: [
                  GoRoute(
                    path: 'product/:id',
                    builder: (context, state) => ProductDetailScreen(
                      productId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'appearance',
                        builder: (context, state) => EditProductAppearanceScreen(
                          productId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => EditProductScreen(
                          productId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => const AddProductScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cart',
                builder: (context, state) => const CartScreen(),
                routes: [
                  GoRoute(
                    path: 'history',
                    builder: (context, state) => const OrderHistoryScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reminders',
                builder: (context, state) => const RemindersScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => ReminderDetailScreen(
                      reminderId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
