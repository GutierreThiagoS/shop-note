import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/confirm_dialog.dart';
import '../auth/auth_controller.dart';
import '../cart/providers/cart_providers.dart';
import '../catalog/providers/catalog_providers.dart';
import '../catalog/widgets/product_avatar.dart';
import '../reminders/providers/reminders_providers.dart';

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

    final upcomingReminders = (reminders.value ?? const [])
        .where((r) => !r.done && r.dateTime.isAfter(DateTime.now()))
        .take(3)
        .toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await confirmAndExitApp(context);
      },
      child: Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: RefreshIndicator(
        onRefresh: () => ref.read(syncNowControllerProvider.notifier).syncNow(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 168,
              backgroundColor: Colors.indigo,
              actions: [
                IconButton(
                  tooltip: 'Sair',
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async {
                    final shouldLogout = await showConfirmDialog(
                      context,
                      title: 'Sair da conta?',
                      message: 'Você vai precisar entrar novamente para '
                          'acessar o catálogo e o carrinho.',
                      confirmLabel: 'Sair',
                      destructive: true,
                    );
                    if (shouldLogout) {
                      await ref
                          .read(authControllerProvider.notifier)
                          .logout();
                    }
                  },
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3949AB), Color(0xFF5C6BC0)],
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
                            'Olá, ${authState.user?.name ?? ''}!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (authState.user?.companyName != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                authState.user!.companyName!,
                                style: TextStyle(
                                  color: Colors.indigo.shade50,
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
                              color: Colors.indigo,
                              onTap: () => context.go('/catalog'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _QuickActionCard(
                              icon: Icons.shopping_cart_outlined,
                              label: 'Carrinho',
                              subtitle: '$cartCount item(s)',
                              color: Colors.teal,
                              onTap: () => context.go('/cart'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _QuickActionCard(
                        icon: Icons.event_note_outlined,
                        label: 'Agenda e lembretes',
                        subtitle: upcomingReminders.isEmpty
                            ? 'Nenhum lembrete próximo'
                            : '${upcomingReminders.length} próximo(s)',
                        color: Colors.deepOrange,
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
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.indigo,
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
                  child: Text(
                    'Próximos lembretes',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: upcomingReminders.isEmpty
                      ? Text(
                          'Nenhum lembrete próximo.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.grey.shade600),
                        )
                      : Column(
                          children: upcomingReminders
                              .map(
                                (reminder) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.deepOrange.shade50,
                                      child: const Icon(
                                        Icons.alarm,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                    title: Text(reminder.title),
                                    subtitle: Text(
                                      DateFormat(
                                        'dd/MM/yyyy HH:mm',
                                      ).format(reminder.dateTime),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Card(
                    color: Colors.indigo.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(Icons.sync, color: Colors.indigo),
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Sincroniza automaticamente a cada 1 hora.',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: Colors.grey.shade700),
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
                                  icon: const Icon(Icons.refresh),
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
                    Icon(Icons.chevron_right, color: Colors.grey.shade400),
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
          ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
