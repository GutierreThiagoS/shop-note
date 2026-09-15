import 'package:drift/drift.dart';

import 'groups_table.dart';
import 'subgroups_table.dart';

/// Tabela de produtos do catálogo.
@DataClassName('ProductRow')
class ProductsTable extends Table {
  @override
  String get tableName => 'products';

  TextColumn get id => text()();
  TextColumn get groupId =>
      text().references(GroupsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get subgroupId =>
      text().references(SubgroupsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  RealColumn get price => real()();
  TextColumn get unit => text().withDefault(const Constant('UN'))();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  TextColumn get imageUrl => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
