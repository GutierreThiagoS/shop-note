import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_item.dart';
import '../local/daos/orders_dao.dart';
import '../local/database/app_database.dart';

/// Histórico de pedidos já finalizados ("carrinhos fechados"), persistido
/// localmente. Cada pedido guarda uma foto de cada produto no momento da
/// compra, então o histórico continua correto mesmo que o produto seja
/// editado ou removido do catálogo depois.
class OrdersRepository {
  OrdersRepository({required OrdersDao ordersDao}) : _ordersDao = ordersDao;

  static const _uuid = Uuid();

  final OrdersDao _ordersDao;

  Stream<List<Order>> watchOrders() {
    return _ordersDao.watchOrders().asyncMap((rows) async {
      return Future.wait(
        rows.map((row) async {
          final items = await _ordersDao.itemsForOrder(row.id);
          final itemCount = items.fold<int>(0, (sum, i) => sum + i.quantity);
          return Order(
            id: row.id,
            createdAt: row.createdAt,
            total: row.total,
            itemCount: itemCount,
          );
        }),
      );
    });
  }

  Future<List<OrderItem>> itemsForOrder(String orderId) async {
    final rows = await _ordersDao.itemsForOrder(orderId);
    return rows.map(_orderItemFromRow).toList();
  }

  /// Finaliza o carrinho atual como um pedido novo ("fecha o carrinho"),
  /// guardando uma foto de cada produto ([items]) com o [total] já
  /// calculado. Não limpa o carrinho — quem chamar isso deve limpar o
  /// carrinho separadamente depois de confirmar que o pedido foi salvo.
  Future<void> finalizeOrder({
    required List<CartItem> items,
    required double total,
  }) async {
    final orderId = _uuid.v4();
    final itemCompanions = items
        .map(
          (item) => OrderItemRowCompanion.insert(
            id: _uuid.v4(),
            orderId: orderId,
            productId: item.product.id,
            productName: item.product.name,
            productSku: item.product.sku,
            unitPrice: item.product.price,
            quantity: Value(item.quantity),
            imagePath: Value(item.product.coverImage),
            iconName: Value(item.product.iconName),
            iconColorIndex: Value(item.product.iconColorIndex),
          ),
        )
        .toList();

    await _ordersDao.createOrder(
      order: OrderRowCompanion.insert(
        id: orderId,
        createdAt: DateTime.now(),
        total: total,
      ),
      items: itemCompanions,
    );
  }

  OrderItem _orderItemFromRow(OrderItemRow row) {
    return OrderItem(
      productId: row.productId,
      productName: row.productName,
      productSku: row.productSku,
      unitPrice: row.unitPrice,
      quantity: row.quantity,
      imagePath: row.imagePath,
      iconName: row.iconName,
      iconColorIndex: row.iconColorIndex,
    );
  }
}
