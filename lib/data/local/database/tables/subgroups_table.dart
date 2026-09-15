import 'package:drift/drift.dart';

import 'groups_table.dart';

/// Tabela de subgrupos de produtos (categoria de nível 2, filha de um grupo).
@DataClassName('SubgroupRow')
class SubgroupsTable extends Table {
  @override
  String get tableName => 'subgroups';

  TextColumn get id => text()();
  TextColumn get groupId =>
      text().references(GroupsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get imageUrl => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
