import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/order_items_table.dart';
import '../database/tables/orders_table.dart';

part 'orders_dao.g.dart';

/// Acesso ao histórico de pedidos finalizados ("carrinhos fechados") no
/// banco local.
@DriftAccessor(tables: [OrdersTable, OrderItemsTable])
class OrdersDao extends DatabaseAccessor<AppDatabase> with _$OrdersDaoMixin {
  OrdersDao(super.db);

  /// Pedidos mais recentes primeiro.
  Stream<List<OrderRow>> watchOrders() {
    return (select(
      ordersTable,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  }

  Future<List<OrderItemRow>> itemsForOrder(String orderId) {
    return (select(
      orderItemsTable,
    )..where((t) => t.orderId.equals(orderId))).get();
  }

  /// Cria um pedido novo e seus itens em uma única transação.
  Future<void> createOrder({
    required OrderRowCompanion order,
    required List<OrderItemRowCompanion> items,
  }) async {
    await db.transaction(() async {
      await into(ordersTable).insert(order);
      if (items.isNotEmpty) {
        await batch((b) => b.insertAll(orderItemsTable, items));
      }
    });
  }
}
