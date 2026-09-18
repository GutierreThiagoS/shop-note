import 'package:drift/drift.dart';

/// Tabela de categorias de produtos.
@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get imageUrl => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Aparência manual (ícone + cor), usada como fallback quando a categoria
  /// não tem [imageUrl]. Mesmo esquema de `ProductsTable` (ver lá).
  TextColumn get iconName => text().nullable()();
  IntColumn get iconColorIndex => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
