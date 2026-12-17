import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/product.dart';
import '../../../providers/providers.dart';
import '../../cart/providers/cart_providers.dart';
import 'product_avatar.dart';

/// Item de produto na listagem do catálogo. Mostra um botão de "+" quando o
/// produto ainda não está no carrinho, e assim que ele entra passa a
/// mostrar um stepper (- quantidade +) para aumentar/remover direto da
/// lista, sem precisar abrir o produto ou ir até o carrinho.
class ProductCard extends ConsumerWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAddToCart,
  });

  final Product product;
  final VoidCallback onTap;

  /// Chamado apenas na primeira adição (quantidade 0 -> 1), para que a tela
  /// de catálogo possa mostrar o snackbar de confirmação como antes.
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final priceFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final quantity = ref.watch(cartQuantityProvider(product.id));
    final cs = context.cs;
    final colors = context.appColors;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ProductAvatar(
                  name: product.name,
                  size: 56,
                  borderRadius: BorderRadius.circular(12),
                  imagePath: product.coverImage,
                  iconName: product.iconName,
                  iconColorIndex: product.iconColorIndex,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${product.sku} · ${product.inStock ? 'Em estoque' : 'Sem estoque'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: product.inStock ? colors.muted : cs.error,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        priceFormat.format(product.price),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _QuantityStepper(
                  quantity: quantity,
                  enabled: product.inStock,
                  onAdd: () {
                    if (quantity <= 0) {
                      onAddToCart();
                    } else {
                      ref
                          .read(cartRepositoryProvider)
                          .updateQuantity(product.id, quantity + 1);
                    }
                  },
                  onRemove: () {
                    ref
                        .read(cartRepositoryProvider)
                        .updateQuantity(product.id, quantity - 1);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.enabled,
    required this.onAdd,
    required this.onRemove,
  });

  final int quantity;
  final bool enabled;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    if (quantity <= 0) {
      return Material(
        color: enabled ? cs.primary : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? onAdd : null,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              Icons.add_shopping_cart_outlined,
              size: 20,
              color: enabled ? cs.onPrimary : cs.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(icon: Icons.remove, onPressed: onRemove),
          SizedBox(
            width: 26,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: cs.onPrimaryContainer,
              ),
            ),
          ),
          _StepperButton(icon: Icons.add, onPressed: enabled ? onAdd : null),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 18,
            color: onPressed == null
                ? context.cs.onSurfaceVariant.withValues(alpha: 0.4)
                : context.cs.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
