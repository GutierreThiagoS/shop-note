import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final settings = ref.watch(themeControllerProvider);
    final seed = settings.palette.seed;

    return MaterialApp.router(
      title: 'ShopNote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(seed: seed, brightness: Brightness.light),
      darkTheme: AppTheme.build(seed: seed, brightness: Brightness.dark),
      themeMode: settings.mode,
      routerConfig: router,
    );
  }
}
