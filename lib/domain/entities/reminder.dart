/// Um lembrete/compromisso da agenda, que pode disparar uma notificação local.
class Reminder {
  final String id;
  final String title;
  final String? notes;
  final DateTime dateTime;
  final bool notificationEnabled;
  final bool done;

  const Reminder({
    required this.id,
    required this.title,
    this.notes,
    required this.dateTime,
    this.notificationEnabled = true,
    this.done = false,
  });

  /// Id numérico estável usado para agendar/cancelar a notificação local,
  /// derivado do hashCode do id (String) do lembrete.
  int get notificationId => id.hashCode & 0x7fffffff;

  bool get isPast => dateTime.isBefore(DateTime.now());

  Reminder copyWith({
    String? id,
    String? title,
    String? notes,
    DateTime? dateTime,
    bool? notificationEnabled,
    bool? done,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      dateTime: dateTime ?? this.dateTime,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      done: done ?? this.done,
    );
  }
}
