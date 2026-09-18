import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/cart_item.dart';
import '../../providers/providers.dart';
import '../catalog/widgets/product_avatar.dart';
import 'providers/cart_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartAsync = ref.watch(cartItemsProvider);
    final total = ref.watch(cartTotalProvider);
    final currentItems = cartAsync.value ?? const <CartItem>[];
    final priceFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await confirmAndExitApp(context);
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppTopBar(
          title: 'Carrinho',
          actions: [
            IconButton(
              tooltip: 'Pedidos finalizados',
              icon: const Icon(Icons.receipt_long_outlined),
              onPressed: () => context.push('/cart/history'),
            ),
            cartAsync.maybeWhen(
              data: (items) => items.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Limpar carrinho',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          title: 'Limpar carrinho?',
                          message:
                              'Todos os produtos serão removidos do '
                              'carrinho.',
                          confirmLabel: 'Limpar',
                          destructive: true,
                        );
                        if (confirmed) {
                          await ref.read(cartRepositoryProvider).clear();
                        }
                      },
                    ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        body: cartAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: Colors.indigo.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.shopping_cart_outlined,
                          size: 44,
                          color: Colors.indigo.shade300,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Seu carrinho está vazio',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Adicione produtos pelo catálogo para vê-los '
                        'listados aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              );
            }
            final itemCount = items.fold<int>(0, (sum, i) => sum + i.quantity);
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.indigo.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$itemCount ${itemCount == 1 ? 'item' : 'itens'}',
                        style: const TextStyle(
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.swipe_left_outlined,
                      size: 14,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Arraste para remover',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...items.map((item) => _CartItemTile(item: item)),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Erro: $error')),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Total do pedido',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      priceFormat.format(total),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        color: Colors.indigo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Finalizar pedido'),
                    onPressed: total > 0
                        ? () async {
                            await ref
                                .read(ordersRepositoryProvider)
                                .finalizeOrder(
                                  items: currentItems,
                                  total: total,
                                );
                            await ref.read(cartRepositoryProvider).clear();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Pedido salvo em "Pedidos finalizados" '
                                  '(simulado — ainda sem integração com o '
                                  'serviço real).',
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartItemTile extends ConsumerWidget {
  const _CartItemTile({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final priceFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final subtotal = item.subtotal;

    return Dismissible(
      key: ValueKey(item.product.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) =>
          ref.read(cartRepositoryProvider).removeItem(item.product.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductAvatar(
              name: item.product.name,
              size: 62,
              borderRadius: BorderRadius.circular(14),
              imagePath: item.product.coverImage,
              iconName: item.product.iconName,
              iconColorIndex: item.product.iconColorIndex,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        priceFormat.format(subtotal),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${priceFormat.format(item.product.price)} / '
                    '${item.product.unit}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 10),
                  _CartQuantityStepper(
                    quantity: item.quantity,
                    onAdd: () => ref
                        .read(cartRepositoryProvider)
                        .updateQuantity(item.product.id, item.quantity + 1),
                    onRemove: () => ref
                        .read(cartRepositoryProvider)
                        .updateQuantity(item.product.id, item.quantity - 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartQuantityStepper extends StatelessWidget {
  const _CartQuantityStepper({
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CartStepperButton(icon: Icons.remove, onPressed: onRemove),
          SizedBox(
            width: 30,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          _CartStepperButton(icon: Icons.add, onPressed: onAdd),
        ],
      ),
    );
  }
}

class _CartStepperButton extends StatelessWidget {
  const _CartStepperButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, size: 16, color: Colors.indigo),
        ),
      ),
    );
  }
}
