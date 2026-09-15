import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/product.dart';
import 'product_avatar.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAddToCart,
  });

  final Product product;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final priceFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ProductAvatar(
                name: product.name,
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
                    const SizedBox(height: 2),
                    Text(
                      '${product.sku} · ${product.inStock ? 'Em estoque' : 'Sem estoque'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: product.inStock
                            ? Colors.grey.shade600
                            : Colors.red.shade400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    priceFormat.format(product.price),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_shopping_cart_outlined),
                    onPressed: product.inStock ? onAddToCart : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
