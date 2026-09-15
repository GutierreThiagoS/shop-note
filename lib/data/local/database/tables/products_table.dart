import 'package:drift/drift.dart';

import 'categories_table.dart';

/// Tabela de produtos do catálogo.
@DataClassName('ProductRow')
class ProductsTable extends Table {
  @override
  String get tableName => 'products';

  TextColumn get id => text()();
  TextColumn get categoryId =>
      text().references(CategoriesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  RealColumn get price => real()();
  TextColumn get unit => text().withDefault(const Constant('UN'))();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  TextColumn get imageUrl => text().nullable()();

  /// Aparência manual (ícone + cor), usada como alternativa/fallback quando
  /// o produto não tem nenhuma imagem em [ProductImagesTable]. [iconName] é
  /// uma chave de `kCatalogIcons` (não um ícone serializado) e
  /// [iconColorIndex] é um índice em `kAvatarColors`.
  TextColumn get iconName => text().nullable()();
  IntColumn get iconColorIndex => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
