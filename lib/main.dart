import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/sync/background_sync_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Prepara o WorkManager para a sincronização periódica em segundo
  // plano (o agendamento em si só ocorre após o login, em
  // AuthController).
  await BackgroundSyncManager.initialize();

  runApp(const ProviderScope(child: App()));
}
