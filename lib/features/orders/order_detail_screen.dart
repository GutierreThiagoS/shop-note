import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_item.dart';
import '../../domain/entities/reminder.dart';
import '../../providers/providers.dart';
import '../reminders/widgets/reminder_ui.dart';
import '../catalog/widgets/product_avatar.dart';
import 'providers/orders_providers.dart';

/// Detalhe de um pedido já finalizado: mostra todos os produtos que
/// estavam no carrinho no momento da compra, com a "foto" de cada um
/// (nome, código, preço e imagem/ícone de então).
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(orderItemsProvider(order.id));
    final priceFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppTopBar(
        title: 'Pedido finalizado',
        actions: [
          IconButton(
            tooltip: 'Agendar este pedido',
            icon: const Icon(Icons.event_repeat_outlined),
            onPressed: () {
              final items = itemsAsync.value ?? const <OrderItem>[];
              if (items.isEmpty) return;
              startNewReminder(
                context,
                kind: ReminderKind.order,
                initialItems: [
                  for (final i in items)
                    ReminderOrderItem(
                      productId: i.productId,
                      name: i.productName,
                      sku: i.productSku,
                      unitPrice: i.unitPrice,
                      unit: 'un',
                      quantity: i.quantity,
                    ),
                ],
              );
            },
          ),
          IconButton(
            tooltip: 'Repetir pedido (enviar ao carrinho)',
            icon: const Icon(Icons.replay),
            onPressed: () => _repeatOrder(
              context,
              ref,
              itemsAsync.value ?? const <OrderItem>[],
            ),
          ),
        ],
      ),
      body: itemsAsync.when(
        data: (items) {
          return Column(
            children: [
              Container(
                width: double.infinity,
                color: context.appColors.card,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.cs.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.receipt_long_outlined,
                        color: context.cs.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateFormat.format(order.createdAt),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${order.itemCount} item(s)',
                            style: TextStyle(color: context.appColors.muted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      priceFormat.format(order.total),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: context.cs.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          'Não foi possível carregar os produtos deste pedido.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.appColors.muted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          return _OrderItemTile(
                            item: items[index],
                            priceFormat: priceFormat,
                          );
                        },
                      ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erro: $error')),
      ),
    );
  }
}

/// Coloca de novo no carrinho todos os produtos de um pedido finalizado.
Future<void> _repeatOrder(
  BuildContext context,
  WidgetRef ref,
  List<OrderItem> items,
) async {
  if (items.isEmpty) return;
  final catalog = ref.read(catalogRepositoryProvider);
  final cart = ref.read(cartRepositoryProvider);
  var added = 0;
  for (final item in items) {
    final product = await catalog.findProductById(item.productId);
    if (product == null) continue;
    await cart.addToCart(product, quantity: item.quantity);
    added++;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        added == items.length
            ? '$added produto(s) adicionados ao carrinho.'
            : '$added de ${items.length} produto(s) adicionados '
                  '(os demais não estão mais no catálogo).',
      ),
      action: SnackBarAction(
        label: 'Ver carrinho',
        onPressed: () => context.go('/cart'),
      ),
    ),
  );
}

class _OrderItemTile extends StatelessWidget {
  const _OrderItemTile({required this.item, required this.priceFormat});

  final OrderItem item;
  final NumberFormat priceFormat;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.appColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appColors.cardBorder),
      ),
      child: Row(
        children: [
          ProductAvatar(
            name: item.productName,
            size: 52,
            borderRadius: BorderRadius.circular(10),
            imagePath: item.imagePath,
            iconName: item.iconName,
            iconColorIndex: item.iconColorIndex,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.productSku} · ${item.quantity}x '
                  '${priceFormat.format(item.unitPrice)}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.appColors.muted),
                ),
              ],
            ),
          ),
          Text(
            priceFormat.format(item.subtotal),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
