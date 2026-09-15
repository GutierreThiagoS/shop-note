import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../auth/auth_controller.dart';
import '../cart/providers/cart_providers.dart';
import '../catalog/providers/catalog_providers.dart';
import '../reminders/providers/reminders_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final lastSync = ref.watch(lastSyncAtProvider);
    final syncNow = ref.watch(syncNowControllerProvider);
    final groups = ref.watch(groupsProvider);
    final cartCount = ref.watch(cartItemCountProvider);
    final reminders = ref.watch(remindersProvider);

    final upcomingReminders = (reminders.value ?? const [])
        .where((r) => !r.done && r.dateTime.isAfter(DateTime.now()))
        .take(3)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Início'),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(syncNowControllerProvider.notifier).syncNow(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Olá, ${authState.user?.name ?? ''}!',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (authState.user?.companyName != null)
              Text(
                authState.user!.companyName!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.sync, color: Colors.indigo),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sincronização de dados',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            lastSync.when(
                              data: (date) => date == null
                                  ? 'Ainda não sincronizado'
                                  : 'Última sincronização: '
                                        '${DateFormat('dd/MM/yyyy HH:mm').format(date)}',
                              loading: () => 'Verificando...',
                              error: (_, __) => 'Não foi possível verificar',
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            'Sincroniza automaticamente a cada 1 hora em '
                            'segundo plano.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    syncNow.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            tooltip: 'Sincronizar agora',
                            icon: const Icon(Icons.refresh),
                            onPressed: () => ref
                                .read(syncNowControllerProvider.notifier)
                                .syncNow(),
                          ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.storefront_outlined,
                    label: 'Catálogo',
                    subtitle: groups.when(
                      data: (g) => '${g.length} grupos',
                      loading: () => '...',
                      error: (_, __) => '-',
                    ),
                    onTap: () => context.go('/catalog'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionCard(
                    icon: Icons.shopping_cart_outlined,
                    label: 'Carrinho',
                    subtitle: '$cartCount item(s)',
                    onTap: () => context.go('/cart'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _QuickActionCard(
              icon: Icons.event_note_outlined,
              label: 'Agenda e lembretes',
              subtitle: '${upcomingReminders.length} próximo(s)',
              onTap: () => context.go('/reminders'),
            ),
            const SizedBox(height: 20),
            Text(
              'Próximos lembretes',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (upcomingReminders.isEmpty)
              Text(
                'Nenhum lembrete próximo.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
              )
            else
              ...upcomingReminders.map(
                (reminder) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.alarm),
                    title: Text(reminder.title),
                    subtitle: Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(reminder.dateTime),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Colors.indigo),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
