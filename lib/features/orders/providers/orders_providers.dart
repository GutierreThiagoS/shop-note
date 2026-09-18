import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/order.dart';
import '../../../domain/entities/order_item.dart';
import '../../../providers/providers.dart';

/// Lista de pedidos já finalizados ("carrinhos fechados"), mais recentes
/// primeiro.
final ordersProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(ordersRepositoryProvider).watchOrders();
});

/// Itens (produtos) de um pedido específico.
final orderItemsProvider = FutureProvider.autoDispose
    .family<List<OrderItem>, String>((ref, orderId) {
      return ref.watch(ordersRepositoryProvider).itemsForOrder(orderId);
    });
