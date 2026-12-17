import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import '../../providers/providers.dart';

/// Nome da tarefa (task) executada pelo WorkManager.
const String syncTaskName = 'br.com.jsleiman.appb2bteste.catalogSync';

/// Nome único da tarefa periódica registrada (evita duplicar o registro).
const String syncPeriodicUniqueName = 'catalogSyncPeriodic';

/// Ponto de entrada executado pelo sistema operacional em um isolate
/// separado, tanto no Android quanto (de forma mais limitada) no iOS.
///
/// Importante: esta função roda fora da árvore de widgets do app, então
/// ela monta seu próprio [ProviderContainer] com os mesmos providers do
/// app (ver lib/providers/providers.dart) para reaproveitar toda a lógica
/// de sincronização já usada no login e no botão "sincronizar agora".
@pragma('vm:entry-point')
void backgroundSyncCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == syncTaskName) {
      WidgetsFlutterBinding.ensureInitialized();
      final container = ProviderContainer();
      try {
        await container.read(catalogRepositoryProvider).syncNow();
      } catch (_) {
        // Falhas de sincronização em background são ignoradas aqui de
        // propósito: a próxima janela de 1h (ou uma sincronização manual)
        // tentará de novo. Para diagnóstico, use o campo de status salvo
        // em SyncMetadataDao.lastSyncStatusKey.
      }
      try {
        // Mantém agendadas as próximas ocorrências das tarefas repetidas
        // da agenda (diário, dias da semana, mensal...).
        await container.read(remindersRepositoryProvider).rescheduleAll();
      } catch (_) {
        // Ignorado: o app também reagenda tudo quando é aberto.
      } finally {
        container.dispose();
      }
    }
    return Future.value(true);
  });
}

/// Registra e gerencia a sincronização periódica em segundo plano.
///
/// Observação sobre iOS: o sistema (BGTaskScheduler) decide quando de fato
/// executar tarefas em segundo plano e não garante uma periodicidade fixa
/// de 1h — ele pode adiar a execução para otimizar bateria. No Android,
/// via WorkManager, a periodicidade de 1h é respeitada de forma confiável
/// mesmo com o app fechado.
class BackgroundSyncManager {
  BackgroundSyncManager._();

  static Future<void> initialize() async {
    await Workmanager().initialize(backgroundSyncCallbackDispatcher);
  }

  static Future<void> registerHourlySync() async {
    await Workmanager().registerPeriodicTask(
      syncPeriodicUniqueName,
      syncTaskName,
      frequency: const Duration(hours: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  static Future<void> cancelHourlySync() async {
    await Workmanager().cancelByUniqueName(syncPeriodicUniqueName);
  }
}
