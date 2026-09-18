import 'package:drift/drift.dart';

import 'orders_table.dart';

/// Itens de um pedido já finalizado. Guarda uma "foto" dos dados do
/// produto no momento da compra (nome, código, preço, imagem, ícone) — de
/// propósito, sem referência de chave estrangeira para [ProductsTable] —
/// para que o histórico continue correto e legível mesmo que o produto
/// seja editado, tenha a aparência trocada ou seja removido do catálogo
/// depois.
@DataClassName('OrderItemRow')
class OrderItemsTable extends Table {
  @override
  String get tableName => 'order_items';

  TextColumn get id => text()();
  TextColumn get orderId =>
      text().references(OrdersTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text()();
  TextColumn get productName => text()();
  TextColumn get productSku => text()();
  RealColumn get unitPrice => real()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  TextColumn get imagePath => text().nullable()();
  TextColumn get iconName => text().nullable()();
  IntColumn get iconColorIndex => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
