import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/sync_metadata_table.dart';

part 'sync_metadata_dao.g.dart';

/// Acesso aos metadados de sincronização (ex.: horário da última sync).
@DriftAccessor(tables: [SyncMetadataTable])
class SyncMetadataDao extends DatabaseAccessor<AppDatabase>
    with _$SyncMetadataDaoMixin {
  SyncMetadataDao(super.db);

  static const lastSyncKey = 'last_sync_at';
  static const lastSyncStatusKey = 'last_sync_status';

  Future<String?> getValue(String key) async {
    final row = await (select(syncMetadataTable)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Stream<String?> watchValue(String key) {
    return (select(syncMetadataTable)..where((t) => t.key.equals(key)))
        .watchSingleOrNull()
        .map((row) => row?.value);
  }

  Future<void> setValue(String key, String value) {
    return into(syncMetadataTable).insertOnConflictUpdate(
      SyncMetadataRowCompanion.insert(key: key, value: value),
    );
  }
}
