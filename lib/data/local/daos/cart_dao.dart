import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/cart_items_table.dart';
import '../database/tables/products_table.dart';

part 'cart_dao.g.dart';

/// Acesso ao carrinho de compras no banco local.
@DriftAccessor(tables: [CartItemsTable, ProductsTable])
class CartDao extends DatabaseAccessor<AppDatabase> with _$CartDaoMixin {
  CartDao(super.db);

  /// Retorna o carrinho já combinado com os dados do produto.
  Stream<List<CartRow>> watchCart() {
    final query = select(cartItemsTable).join([
      innerJoin(
        productsTable,
        productsTable.id.equalsExp(cartItemsTable.productId),
      ),
    ]);
    return query.watch().map((rows) {
      return rows.map((row) {
        return CartRow(
          product: row.readTable(productsTable),
          quantity: row.readTable(cartItemsTable).quantity,
        );
      }).toList();
    });
  }

  Future<int> quantityOf(String productId) async {
    final row = await (select(cartItemsTable)
          ..where((t) => t.productId.equals(productId)))
        .getSingleOrNull();
    return row?.quantity ?? 0;
  }

  Future<void> upsertItem(String productId, int quantity) {
    return into(cartItemsTable).insertOnConflictUpdate(
      CartItemRowCompanion.insert(
        productId: productId,
        quantity: Value(quantity),
      ),
    );
  }

  Future<void> removeItem(String productId) {
    return (delete(cartItemsTable)
          ..where((t) => t.productId.equals(productId)))
        .go();
  }

  Future<void> clear() {
    return delete(cartItemsTable).go();
  }
}

class CartRow {
  final ProductRow product;
  final int quantity;

  CartRow({required this.product, required this.quantity});
}
