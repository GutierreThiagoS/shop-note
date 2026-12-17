import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../auth/auth_controller.dart';
import '../auth/widgets/auth_widgets.dart';
import '../cart/providers/cart_providers.dart';
import '../catalog/providers/catalog_providers.dart';
import '../catalog/widgets/product_avatar.dart';
import '../lists/widgets/home_lists_section.dart';
import '../reminders/providers/reminders_providers.dart';
import '../reminders/widgets/reminder_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final lastSync = ref.watch(lastSyncAtProvider);
    final syncNow = ref.watch(syncNowControllerProvider);
    final categories = ref.watch(categoriesProvider);
    final featuredProducts = ref.watch(productsProvider(const ProductsQuery()));
    final cartCount = ref.watch(cartItemCountProvider);
    final reminders = ref.watch(remindersProvider);

    final cs = context.cs;
    final colors = context.appColors;

    final allReminders = reminders.value ?? const [];
    final upcomingReminders = upcomingAgenda(allReminders, limit: 3);
    final todayPending = agendaForDay(
      allReminders,
      DateTime.now(),
    ).where((e) => !e.isDone).length;
    final overdueCount = allReminders.where((r) => r.isOverdue).length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await confirmAndExitApp(context);
      },
      child: Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(syncNowControllerProvider.notifier).syncNow(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 168,
              backgroundColor: colors.header,
              foregroundColor: colors.onHeader,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Aparência',
                  icon: Icon(Icons.palette_outlined, color: colors.onHeader),
                  onPressed: () => context.push('/appearance'),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    tooltip: 'Meu perfil',
                    onPressed: () => context.push('/profile'),
                    icon: UserAvatar(user: authState.user, size: 34),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.header,
                        Color.lerp(colors.header, cs.tertiary, 0.45)!,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'ShopNote',
                            style: TextStyle(
                              color: colors.onHeader.withValues(alpha: 0.8),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Olá, ${authState.user?.firstName ?? ''}!',
                            style: TextStyle(
                              color: colors.onHeader,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (authState.user != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                authState.user!.subtitle,
                                style: TextStyle(
                                  color: colors.onHeader.withValues(alpha: 0.85),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildListDelegate([
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const HomeListsSection(),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.storefront_outlined,
                              label: 'Catálogo',
                              subtitle: categories.when(
                                data: (c) => '${c.length} categorias',
                                loading: () => '...',
                                error: (_, __) => '-',
                              ),
                              color: cs.primary,
                              onTap: () => context.go('/catalog'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.shopping_cart_outlined,
                              label: 'Carrinho',
                              subtitle: '$cartCount item(s)',
                              color: cs.tertiary,
                              onTap: () => context.go('/cart'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _QuickActionCard(
                        icon: Icons.event_note_outlined,
                        label: 'Agenda',
                        subtitle: [
                          todayPending == 0
                              ? 'Nada para hoje'
                              : '$todayPending para hoje',
                          if (overdueCount > 0) '$overdueCount atrasada(s)',
                        ].join(' · '),
                        color: colors.warning,
                        wide: true,
                        onTap: () => context.go('/reminders'),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Produtos em destaque',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          TextButton(
                            onPressed: () => context.go('/catalog'),
                            child: const Text('Ver tudo'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 148,
                  child: featuredProducts.when(
                    data: (items) {
                      if (items.isEmpty) {
                        return const Center(
                          child: Text('Nenhum produto sincronizado ainda.'),
                        );
                      }
                      final featured = items.take(10).toList();
                      return ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: featured.length,
                        itemBuilder: (context, index) {
                          final product = featured[index];
                          final priceFormat = NumberFormat.currency(
                            locale: 'pt_BR',
                            symbol: 'R\$',
                          );
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: SizedBox(
                              width: 128,
                              child: Card(
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => context.push(
                                    '/catalog/product/${product.id}',
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ProductAvatar(
                                          name: product.name,
                                          size: 44,
                                          imagePath: product.coverImage,
                                          iconName: product.iconName,
                                          iconColorIndex:
                                              product.iconColorIndex,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          priceFormat.format(product.price),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: cs.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(child: Text('Erro: $error')),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Próximas tarefas',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => startNewReminder(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Agendar'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: upcomingReminders.isEmpty
                      ? Text(
                          'Nenhuma tarefa agendada.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.muted),
                        )
                      : Column(
                          children: [
                            for (final entry in upcomingReminders)
                              AgendaTile(entry: entry, showDate: true),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Card(
                    color: cs.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(Icons.sync, color: cs.onPrimaryContainer),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lastSync.when(
                                    data: (date) => date == null
                                        ? 'Ainda não sincronizado'
                                        : 'Última sincronização: '
                                              '${DateFormat('dd/MM/yyyy HH:mm').format(date)}',
                                    loading: () => 'Verificando...',
                                    error: (_, __) =>
                                        'Não foi possível verificar',
                                  ),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: cs.onPrimaryContainer,
                                  ),
                                ),
                                Text(
                                  'Sincroniza automaticamente a cada 1 hora.',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: cs.onPrimaryContainer
                                            .withValues(alpha: 0.8),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          syncNow.isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : IconButton(
                                  tooltip: 'Sincronizar agora',
                                  icon: Icon(
                                    Icons.refresh,
                                    color: cs.onPrimaryContainer,
                                  ),
                                  onPressed: () => ref
                                      .read(syncNowControllerProvider.notifier)
                                      .syncNow(),
                                ),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),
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
    required this.color,
    required this.onTap,
    this.wide = false,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: wide
              ? Row(
                  children: [
                    _iconBadge(),
                    const SizedBox(width: 12),
                    Expanded(child: _labels(context)),
                    Icon(
                      Icons.chevron_right,
                      color: context.appColors.muted,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _iconBadge(),
                    const SizedBox(height: 10),
                    _labels(context),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _iconBadge() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color),
    );
  }

  Widget _labels(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(
          subtitle,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.appColors.muted),
        ),
      ],
    );
  }
}
