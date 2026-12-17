import 'package:drift/drift.dart';

/// Listas de compras ("Mercado da semana", "Reposição da loja"...).
@DataClassName('ShoppingListRow')
class ShoppingListsTable extends Table {
  @override
  String get tableName => 'shopping_lists';

  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Nome do ícone (ver `kListIcons` em list_ui.dart).
  TextColumn get icon => text().withDefault(const Constant('cart'))();

  /// Orçamento opcional, em reais.
  RealColumn get budget => real().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Itens das listas: texto livre ou ligados a um produto do catálogo.
@DataClassName('ShoppingListItemRow')
class ShoppingListItemsTable extends Table {
  @override
  String get tableName => 'shopping_list_items';

  TextColumn get id => text()();
  TextColumn get listId => text()();
  TextColumn get name => text()();
  RealColumn get quantity => real().withDefault(const Constant(1))();

  /// Unidade livre ("un", "kg", "cx"...).
  TextColumn get unit => text().nullable()();

  /// Preço unitário estimado (opcional).
  RealColumn get unitPrice => real().nullable()();

  /// Preenchidos quando o item veio do catálogo.
  TextColumn get productId => text().nullable()();
  TextColumn get sku => text().nullable()();

  /// Setor do mercado (Hortifruti, Limpeza...), opcional.
  TextColumn get section => text().nullable()();

  BoolColumn get checked => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
