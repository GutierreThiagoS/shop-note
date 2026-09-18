import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/cart_item.dart';
import '../../../providers/providers.dart';

final cartItemsProvider = StreamProvider<List<CartItem>>((ref) {
  return ref.watch(cartRepositoryProvider).watchCart();
});

final cartTotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartItemsProvider).value ?? const [];
  return items.fold<double>(0, (sum, item) => sum + item.subtotal);
});

final cartItemCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartItemsProvider).value ?? const [];
  return items.fold<int>(0, (sum, item) => sum + item.quantity);
});

/// Quantidade de um produto específico já no carrinho (0 se não estiver).
/// Usado para mostrar o "stepper" de + / - direto na listagem do catálogo,
/// sem precisar abrir o produto ou ir até a tela do carrinho.
final cartQuantityProvider = Provider.family<int, String>((ref, productId) {
  final items = ref.watch(cartItemsProvider).value ?? const [];
  for (final item in items) {
    if (item.product.id == productId) return item.quantity;
  }
  return 0;
});
