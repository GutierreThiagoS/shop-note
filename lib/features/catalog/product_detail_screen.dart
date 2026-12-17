import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/reminder.dart';
import '../reminders/widgets/reminder_ui.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../providers/providers.dart';
import 'providers/catalog_providers.dart';
import 'widgets/product_image_carousel.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productByIdProvider(widget.productId));
    final priceFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final cs = context.cs;
    final colors = context.appColors;
    final cardDecoration = BoxDecoration(
      color: colors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: colors.cardBorder),
    );

    return Scaffold(
      appBar: AppTopBar(
        title: 'Detalhes do produto',
        actions: [
          IconButton(
            tooltip: 'Agendar compra',
            icon: const Icon(Icons.event_repeat_outlined),
            onPressed: () {
              final product = productAsync.value;
              if (product == null) return;
              startNewReminder(
                context,
                kind: ReminderKind.order,
                initialItems: [
                  ReminderOrderItem(
                    productId: product.id,
                    name: product.name,
                    sku: product.sku,
                    unitPrice: product.price,
                    unit: product.unit,
                    quantity: _quantity,
                  ),
                ],
              );
            },
          ),
          IconButton(
            tooltip: 'Editar produto',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                context.push('/catalog/product/${widget.productId}/edit'),
          ),
          IconButton(
            tooltip: 'Editar aparência',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => context.push(
              '/catalog/product/${widget.productId}/appearance',
            ),
          ),
        ],
      ),
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return const Center(child: Text('Produto não encontrado.'));
          }
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: cardDecoration.copyWith(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ProductImageCarousel(
                          images: product.images,
                          productName: product.name,
                          iconName: product.iconName,
                          iconColorIndex: product.iconColorIndex,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            priceFormat.format(product.price),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: cs.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '/ ${product.unit}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colors.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        decoration: cardDecoration,
                        child: Column(
                          children: [
                            _InfoRow(
                              icon: Icons.qr_code_2_outlined,
                              label: 'Código (SKU)',
                              value: product.sku,
                            ),
                            Divider(
                              height: 1,
                              indent: 48,
                              endIndent: 16,
                              color: colors.cardBorder,
                            ),
                            _InfoRow(
                              icon: Icons.straighten_outlined,
                              label: 'Unidade de venda',
                              value: product.unit,
                            ),
                            Divider(
                              height: 1,
                              indent: 48,
                              endIndent: 16,
                              color: colors.cardBorder,
                            ),
                            _InfoRow(
                              icon: product.inStock
                                  ? Icons.inventory_2_outlined
                                  : Icons.remove_shopping_cart_outlined,
                              label: 'Estoque',
                              value: product.inStock
                                  ? '${product.stock} un. disponíveis'
                                  : 'Sem estoque',
                              valueColor: product.inStock
                                  ? colors.success
                                  : cs.error,
                            ),
                          ],
                        ),
                      ),
                      if (product.description != null &&
                          product.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: cardDecoration,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.notes_outlined,
                                    size: 18,
                                    color: colors.muted,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Descrição',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                product.description!,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: cs.onSurface.withValues(
                                        alpha: 0.8,
                                      ),
                                      height: 1.45,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: colors.card,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove),
                              color: cs.onPrimaryContainer,
                              onPressed: _quantity > 1
                                  ? () => setState(() => _quantity--)
                                  : null,
                            ),
                            SizedBox(
                              width: 30,
                              child: Text(
                                '$_quantity',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: cs.onPrimaryContainer,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add),
                              color: cs.onPrimaryContainer,
                              onPressed: () => setState(() => _quantity++),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.add_shopping_cart_outlined),
                          label: const Text('Adicionar ao carrinho'),
                          onPressed: product.inStock
                              ? () async {
                                  await ref
                                      .read(cartRepositoryProvider)
                                      .addToCart(product, quantity: _quantity);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${product.name} adicionado ao carrinho',
                                      ),
                                    ),
                                  );
                                  setState(() => _quantity = 1);
                                }
                              : null,
                        ),
                      ),
                    ],
                  ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.appColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(
                color: context.appColors.muted,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w600, color: valueColor),
          ),
        ],
      ),
    );
  }
}
