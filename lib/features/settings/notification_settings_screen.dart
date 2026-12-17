import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../providers/providers.dart';

/// Diagnóstico e ajustes das notificações da agenda: mostra se as
/// permissões estão liberadas, quantos avisos estão agendados e permite
/// enviar notificações de teste.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  bool? _enabled;
  bool? _exact;
  int? _pending;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Ao voltar das configurações do sistema, atualiza o status.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final service = ref.read(notificationServiceProvider);
    final enabled = await service.areNotificationsEnabled();
    final exact = await service.canScheduleExact();
    final pending = await service.pendingCount();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _exact = exact;
      _pending = pending;
    });
  }

  Future<void> _run(Future<void> Function() action, String message) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _snack(message);
    } catch (e) {
      if (mounted) _snack('Erro: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(notificationServiceProvider);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppTopBar(
        title: 'Notificações',
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _StatusTile(
                  ok: _enabled,
                  title: 'Notificações do app',
                  okText: 'Permitidas',
                  badText: 'Bloqueadas — toque para permitir',
                  onTap: _enabled == false
                      ? () => _run(
                          service.requestPermission,
                          'Se não aparecer o pedido, libere em '
                              'Configurações > Apps > ShopNote > '
                              'Notificações.',
                        )
                      : null,
                ),
                const Divider(height: 1),
                _StatusTile(
                  ok: _exact,
                  title: 'Alarmes e lembretes (horário exato)',
                  okText: 'Liberado — avisos na hora certa',
                  badText:
                      'Não liberado — avisos podem atrasar ou não tocar. '
                      'Toque para liberar.',
                  onTap: _exact == false
                      ? () => _run(
                          service.requestExactAlarmPermission,
                          'Ative "Permitir definição de alarmes e lembretes" '
                              'e volte para o app.',
                        )
                      : null,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.schedule, color: colors.muted),
                  title: const Text('Avisos agendados agora'),
                  trailing: Text(
                    _pending == null
                        ? '…'
                        : _pending! < 0
                        ? '?'
                        : '$_pending',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Testar',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.muted,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () => _run(
                    service.showTestNow,
                    'Notificação enviada. Ela apareceu na barra?',
                  ),
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Enviar notificação agora'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _run(
                    () => service.scheduleTest(const Duration(minutes: 1)),
                    'Agendada para daqui a 1 minuto. Pode bloquear a tela '
                        'ou fechar o app para testar.',
                  ),
            icon: const Icon(Icons.timer_outlined),
            label: const Text('Agendar teste para daqui a 1 minuto'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => _run(
                    () => ref.read(remindersRepositoryProvider).rescheduleAll(),
                    'Todos os lembretes foram reagendados.',
                  ),
            icon: const Icon(Icons.event_repeat_outlined),
            label: const Text('Reagendar todos os lembretes'),
          ),
          const SizedBox(height: 24),
          Card(
            margin: EdgeInsets.zero,
            color: colors.warning.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.battery_alert_outlined, color: colors.warning),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Economia de bateria',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Alguns celulares (Motorola, Xiaomi, Samsung…) bloqueiam '
                    'avisos de apps fechados para economizar bateria. Se o '
                    'teste de 1 minuto não tocar com o app fechado:\n\n'
                    '1. Configurações > Apps > ShopNote > Bateria\n'
                    '2. Escolha "Sem restrições" (ou "Não otimizar")\n'
                    '3. Não feche o app arrastando na lista de recentes '
                    'enquanto testa.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.ok,
    required this.title,
    required this.okText,
    required this.badText,
    this.onTap,
  });

  final bool? ok;
  final String title;
  final String okText;
  final String badText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final icon = ok == null
        ? Icons.hourglass_empty
        : ok!
        ? Icons.check_circle
        : Icons.error;
    final color = ok == null
        ? colors.muted
        : ok!
        ? colors.success
        : context.cs.error;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title),
      subtitle: Text(
        ok == null ? 'Verificando…' : (ok! ? okText : badText),
        style: TextStyle(color: ok == false ? context.cs.error : null),
      ),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
