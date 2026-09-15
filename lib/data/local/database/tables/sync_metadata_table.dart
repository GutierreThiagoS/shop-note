import 'package:drift/drift.dart';

/// Tabela simples de chave/valor para guardar metadados de sincronização,
/// como o horário da última sincronização bem-sucedida.
@DataClassName('SyncMetadataRow')
class SyncMetadataTable extends Table {
  @override
  String get tableName => 'sync_metadata';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
