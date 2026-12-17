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

  Future<Reminder?> findById(String id) async {
    final row = await _remindersDao.findById(id);
    return row == null ? null : _reminderFromRow(row);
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
        kind: Value(reminder.kind.name),
        recurrenceJson: Value(
          reminder.isRecurring ? reminder.recurrence.encode() : null,
        ),
        advanceMinutes: Value(reminder.advanceMinutes),
        lastCompletedAt: Value(reminder.lastCompletedAt),
        itemsJson: Value(Reminder.encodeItems(reminder.items)),
        checklistJson: Value(Reminder.encodeChecklist(reminder.checklist)),
        clientName: Value(reminder.clientName),
        address: Value(reminder.address),
        phone: Value(reminder.phone),
      ),
    );

    await _notificationService.scheduleReminder(reminder);
  }

  /// Conclui uma ocorrência. Em tarefas únicas marca como concluída; em
  /// tarefas repetidas registra a ocorrência e passa para a próxima.
  Future<void> completeOccurrence(
    Reminder reminder, [
    DateTime? occurrence,
  ]) async {
    if (!reminder.isRecurring) {
      await save(reminder.copyWith(done: true));
      return;
    }
    final target = occurrence ?? reminder.nextOccurrence() ?? DateTime.now();
    // Checklist volta a ficar desmarcado para a próxima vez.
    final resetChecklist = reminder.checklist
        .map((c) => c.copyWith(done: false))
        .toList();
    final updated = reminder.copyWith(
      lastCompletedAt: target,
      checklist: resetChecklist,
    );
    // Se não sobrou nenhuma ocorrência, encerra a tarefa.
    final next = updated.recurrence.nextAfter(updated.dateTime, target);
    await save(next == null ? updated.copyWith(done: true) : updated);
  }

  /// Desfaz a conclusão (volta a ficar pendente).
  Future<void> reopen(Reminder reminder) async {
    await save(reminder.copyWith(done: false, clearLastCompletedAt: true));
  }

  Future<void> snooze(Reminder reminder, DateTime? occurrence) {
    return _notificationService.snooze(reminder, occurrence);
  }

  Future<void> delete(Reminder reminder) async {
    await _remindersDao.delete_(reminder.id);
    await _notificationService.cancelReminder(reminder);
  }

  /// Reagenda as notificações de todos os lembretes. Chamado ao abrir o
  /// app e na sincronização de 1h em 1h, para que tarefas repetidas
  /// sempre tenham as próximas ocorrências agendadas no sistema.
  Future<void> rescheduleAll() async {
    final rows = await _remindersDao.getAll();
    for (final row in rows) {
      final reminder = _reminderFromRow(row);
      if (reminder.done || !reminder.notificationEnabled) continue;
      await _notificationService.scheduleReminder(reminder);
    }
  }

  Reminder _reminderFromRow(ReminderRow row) {
    return Reminder(
      id: row.id,
      kind: ReminderKind.values.firstWhere(
        (k) => k.name == row.kind,
        orElse: () => ReminderKind.simple,
      ),
      title: row.title,
      notes: row.notes,
      dateTime: row.scheduledAt,
      recurrence: ReminderRecurrence.decode(row.recurrenceJson),
      advanceMinutes: row.advanceMinutes,
      notificationEnabled: row.notificationEnabled,
      done: row.done,
      lastCompletedAt: row.lastCompletedAt,
      items: Reminder.decodeItems(row.itemsJson),
      checklist: Reminder.decodeChecklist(row.checklistJson),
      clientName: row.clientName,
      address: row.address,
      phone: row.phone,
    );
  }
}
