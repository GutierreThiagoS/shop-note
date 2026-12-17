import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/reminders_table.dart';

part 'reminders_dao.g.dart';

/// Acesso aos lembretes/agenda no banco local.
@DriftAccessor(tables: [RemindersTable])
class RemindersDao extends DatabaseAccessor<AppDatabase>
    with _$RemindersDaoMixin {
  RemindersDao(super.db);

  Stream<List<ReminderRow>> watchAll() {
    return (select(remindersTable)
          ..orderBy([(t) => OrderingTerm.asc(t.scheduledAt)]))
        .watch();
  }

  Future<List<ReminderRow>> getAll() {
    return select(remindersTable).get();
  }

  Future<ReminderRow?> findById(String id) {
    return (select(remindersTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> upsert(ReminderRowCompanion reminder) {
    return into(remindersTable).insertOnConflictUpdate(reminder);
  }

  Future<void> delete_(String id) {
    return (delete(remindersTable)..where((t) => t.id.equals(id))).go();
  }
}
