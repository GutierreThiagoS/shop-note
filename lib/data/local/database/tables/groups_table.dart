import 'package:drift/drift.dart';

/// Tabela de grupos de produtos (categoria de nível 1).
///
/// O nome da classe de dados é explicitado com [DataClassName] porque o
/// nome padrão da tabela ("GroupsTable") não termina em "s" isolado, o que
/// faria o drift gerar uma classe de dados com o mesmo nome da tabela.
@DataClassName('GroupRow')
class GroupsTable extends Table {
  @override
  String get tableName => 'groups';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get imageUrl => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
