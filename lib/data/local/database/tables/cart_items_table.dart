import 'package:drift/drift.dart';

import 'products_table.dart';

/// Tabela do carrinho de compras (persistido localmente).
@DataClassName('CartItemRow')
class CartItemsTable extends Table {
  @override
  String get tableName => 'cart_items';

  TextColumn get productId =>
      text().references(ProductsTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get quantity => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {productId};
}
