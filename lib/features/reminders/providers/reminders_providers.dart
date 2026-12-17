import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/reminder.dart';
import '../../../providers/providers.dart';

final remindersProvider = StreamProvider<List<Reminder>>((ref) {
  return ref.watch(remindersRepositoryProvider).watchAll();
});

/// Um lembrete específico, atualizado em tempo real.
final reminderByIdProvider = Provider.family<AsyncValue<Reminder?>, String>((
  ref,
  id,
) {
  return ref.watch(remindersProvider).whenData((list) {
    for (final r in list) {
      if (r.id == id) return r;
    }
    return null;
  });
});

/// Uma ocorrência de lembrete em um dia (usada na lista e no calendário).
class AgendaEntry {
  const AgendaEntry({required this.reminder, required this.at});

  final Reminder reminder;
  final DateTime at;

  bool get isDone => reminder.isOccurrenceDone(at);

  bool get isOverdue => !isDone && at.isBefore(DateTime.now());
}

/// Ocorrências de todos os lembretes em um dia, ordenadas pelo horário.
List<AgendaEntry> agendaForDay(List<Reminder> reminders, DateTime day) {
  final start = DateTime(day.year, day.month, day.day);
  final end = start.add(const Duration(hours: 23, minutes: 59));
  final entries = <AgendaEntry>[];
  for (final r in reminders) {
    for (final at in r.recurrence.occurrencesBetween(r.dateTime, start, end)) {
      entries.add(AgendaEntry(reminder: r, at: at));
    }
  }
  entries.sort((a, b) => a.at.compareTo(b.at));
  return entries;
}

/// Próximas tarefas pendentes (próxima ocorrência de cada lembrete).
List<AgendaEntry> upcomingAgenda(List<Reminder> reminders, {int? limit}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final entries = <AgendaEntry>[];
  for (final r in reminders) {
    final next = r.nextOccurrence(now);
    if (next == null || next.isBefore(today)) continue;
    entries.add(AgendaEntry(reminder: r, at: next));
  }
  entries.sort((a, b) => a.at.compareTo(b.at));
  if (limit != null && entries.length > limit) {
    return entries.sublist(0, limit);
  }
  return entries;
}
