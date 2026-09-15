import 'package:drift/drift.dart' show Value;

import '../../domain/entities/reminder.dart';
import '../../services/notifications/notification_service.dart';
import '../local/daos/reminders_dao.dart';
import '../local/database/app_database.dart';

/// Repositório de lembretes/agenda: persiste no Drift e mantém as
/// notificações locais sincronizadas com o que está salvo.
class RemindersRepository {
  RemindersRepository({
    required RemindersDao remindersDao,
    required NotificationService notificationService,
  }) : _remindersDao = remindersDao,
       _notificationService = notificationService;

  final RemindersDao _remindersDao;
  final NotificationService _notificationService;

  Stream<List<Reminder>> watchAll() {
    return _remindersDao.watchAll().map(
      (rows) => rows.map(_reminderFromRow).toList(),
    );
  }

  Future<void> save(Reminder reminder) async {
    await _remindersDao.upsert(
      ReminderRowCompanion.insert(
        id: reminder.id,
        title: reminder.title,
        notes: Value(reminder.notes),
        scheduledAt: reminder.dateTime,
        notificationEnabled: Value(reminder.notificationEnabled),
        done: Value(reminder.done),
      ),
    );

    await _notificationService.cancel(reminder.notificationId);
    if (reminder.notificationEnabled &&
        !reminder.done &&
        reminder.dateTime.isAfter(DateTime.now())) {
      await _notificationService.scheduleReminder(reminder);
    }
  }

  Future<void> delete(Reminder reminder) async {
    await _remindersDao.delete_(reminder.id);
    await _notificationService.cancel(reminder.notificationId);
  }

  Reminder _reminderFromRow(ReminderRow row) {
    return Reminder(
      id: row.id,
      title: row.title,
      notes: row.notes,
      dateTime: row.scheduledAt,
      notificationEnabled: row.notificationEnabled,
      done: row.done,
    );
  }
}
