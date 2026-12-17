import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/cart/providers/cart_providers.dart';
import '../../features/reminders/providers/reminders_providers.dart';
import '../../providers/providers.dart';
import '../../services/notifications/notification_service.dart';

/// Shell com a navegação inferior (bottom navigation) com as 4 abas
/// principais do app: Home, Catálogo, Carrinho e Agenda/Lembretes.
///
/// Também trata os toques nas notificações da agenda (abrir a tarefa,
/// "Concluir" e "Adiar 10 min") e reagenda as tarefas repetidas sempre
/// que o app é aberto.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  StreamSubscription<ReminderNotificationEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    final service = ref.read(notificationServiceProvider);
    _subscription = service.events.listen(_handleEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final launch = await service.takeLaunchEvent();
      if (launch != null) await _handleEvent(launch);
      unawaited(ref.read(remindersRepositoryProvider).rescheduleAll());
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _handleEvent(ReminderNotificationEvent event) async {
    final repo = ref.read(remindersRepositoryProvider);
    final reminder = await repo.findById(event.reminderId);
    if (!mounted || reminder == null) return;

    switch (event.action) {
      case ReminderNotificationAction.open:
        context.go('/reminders/${reminder.id}');
      case ReminderNotificationAction.complete:
        await repo.completeOccurrence(reminder, event.occurrence);
        _showSnack('"${reminder.title}" concluído.');
      case ReminderNotificationAction.snooze:
        await repo.snooze(reminder, event.occurrence);
        _showSnack('Vou te lembrar de novo em 10 minutos.');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartItemCountProvider);
    final reminders = ref.watch(remindersProvider).value ?? const [];
    final todayPending = agendaForDay(
      reminders,
      DateTime.now(),
    ).where((e) => !e.isDone).length;
    final navigationShell = widget.navigationShell;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Catálogo',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: const Icon(Icons.shopping_cart),
            label: 'Carrinho',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('$todayPending'),
              isLabelVisible: todayPending > 0,
              child: const Icon(Icons.event_note_outlined),
            ),
            selectedIcon: const Icon(Icons.event_note),
            label: 'Agenda',
          ),
        ],
      ),
    );
  }
}
