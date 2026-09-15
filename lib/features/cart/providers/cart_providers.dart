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
