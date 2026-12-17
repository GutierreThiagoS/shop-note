import 'dart:convert';

/// Como um lembrete se repete.
enum RecurrenceType {
  none,
  daily,
  weekdays,
  weekly,
  monthlyDay,
  monthlyWeekday,
  everyNDays,
}

/// Regra de repetição de um lembrete. A data/hora "âncora" (primeira
/// ocorrência) fica no próprio [Reminder.dateTime]; esta classe só diz
/// em quais dias ele volta a acontecer, sempre no mesmo horário.
class ReminderRecurrence {
  const ReminderRecurrence({
    this.type = RecurrenceType.none,
    this.weekdays = const {},
    this.interval = 2,
    this.endDate,
    this.maxOccurrences,
  });

  static const none = ReminderRecurrence();

  final RecurrenceType type;

  /// Dias da semana (1 = segunda ... 7 = domingo, igual a
  /// [DateTime.weekday]) usados em [RecurrenceType.weekdays].
  final Set<int> weekdays;

  /// Intervalo em dias para [RecurrenceType.everyNDays].
  final int interval;

  /// Último dia em que o lembrete pode acontecer (inclusive).
  final DateTime? endDate;

  /// Número máximo de ocorrências (contando a primeira).
  final int? maxOccurrences;

  bool get isRecurring => type != RecurrenceType.none;

  ReminderRecurrence copyWith({
    RecurrenceType? type,
    Set<int>? weekdays,
    int? interval,
    DateTime? endDate,
    bool clearEndDate = false,
    int? maxOccurrences,
    bool clearMaxOccurrences = false,
  }) {
    return ReminderRecurrence(
      type: type ?? this.type,
      weekdays: weekdays ?? this.weekdays,
      interval: interval ?? this.interval,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      maxOccurrences: clearMaxOccurrences
          ? null
          : (maxOccurrences ?? this.maxOccurrences),
    );
  }

  // -------------------------------------------------------------------------
  // Cálculo de ocorrências
  // -------------------------------------------------------------------------

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static int _daysBetween(DateTime a, DateTime b) {
    // Usa UTC para não sofrer com horário de verão.
    final ua = DateTime.utc(a.year, a.month, a.day);
    final ub = DateTime.utc(b.year, b.month, b.day);
    return ub.difference(ua).inDays;
  }

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// O "padrão" do dia bate com a regra (sem olhar fim/limite).
  bool _patternMatches(DateTime anchor, DateTime day) {
    return switch (type) {
      RecurrenceType.none => _daysBetween(anchor, day) == 0,
      RecurrenceType.daily => true,
      RecurrenceType.weekdays => weekdays.contains(day.weekday),
      RecurrenceType.weekly => day.weekday == anchor.weekday,
      RecurrenceType.everyNDays =>
        _daysBetween(anchor, day) % (interval < 1 ? 1 : interval) == 0,
      RecurrenceType.monthlyDay =>
        day.day ==
            (anchor.day > _daysInMonth(day.year, day.month)
                ? _daysInMonth(day.year, day.month)
                : anchor.day),
      RecurrenceType.monthlyWeekday =>
        day.weekday == anchor.weekday &&
            (day.day - 1) ~/ 7 == (anchor.day - 1) ~/ 7,
    };
  }

  /// Quantas ocorrências existem entre a âncora e [day] (inclusive).
  int _occurrenceNumber(DateTime anchor, DateTime day) {
    var count = 0;
    final total = _daysBetween(anchor, day);
    for (var i = 0; i <= total; i++) {
      final d = DateTime(anchor.year, anchor.month, anchor.day + i);
      if (_patternMatches(anchor, d)) count++;
    }
    return count;
  }

  /// Verdadeiro se o lembrete acontece no dia [day] (o horário é ignorado).
  bool occursOn(DateTime anchor, DateTime day) {
    final a = _day(anchor);
    final d = _day(day);
    if (d.isBefore(a)) return false;
    if (endDate != null && d.isAfter(_day(endDate!))) return false;
    if (!_patternMatches(a, d)) return false;
    if (maxOccurrences != null && _occurrenceNumber(a, d) > maxOccurrences!) {
      return false;
    }
    return true;
  }

  /// Ocorrências (com horário) entre [from] e [to], inclusive.
  List<DateTime> occurrencesBetween(
    DateTime anchor,
    DateTime from,
    DateTime to, {
    int limit = 500,
  }) {
    final result = <DateTime>[];
    if (to.isBefore(from)) return result;
    var start = _day(from);
    if (start.isBefore(_day(anchor))) start = _day(anchor);
    final days = _daysBetween(start, to);

    if (!isRecurring) {
      if (!anchor.isBefore(from) && !anchor.isAfter(to)) result.add(anchor);
      return result;
    }

    // Contagem incremental para respeitar maxOccurrences sem recalcular
    // tudo a cada dia.
    var count = maxOccurrences == null
        ? 0
        : _occurrenceNumber(_day(anchor), start.subtract(const Duration(days: 1)));

    for (var i = 0; i <= days && result.length < limit; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      if (endDate != null && d.isAfter(_day(endDate!))) break;
      if (!_patternMatches(_day(anchor), d)) continue;
      count++;
      if (maxOccurrences != null && count > maxOccurrences!) break;
      final at = DateTime(d.year, d.month, d.day, anchor.hour, anchor.minute);
      if (at.isBefore(from) || at.isAfter(to)) continue;
      result.add(at);
    }
    return result;
  }

  /// Próxima ocorrência estritamente depois de [after] (procura até ~3
  /// anos à frente). `null` quando a repetição já terminou.
  DateTime? nextAfter(DateTime anchor, DateTime after) {
    if (!isRecurring) return anchor.isAfter(after) ? anchor : null;
    final list = occurrencesBetween(
      anchor,
      after.add(const Duration(minutes: 1)),
      after.add(const Duration(days: 366 * 3)),
      limit: 1,
    );
    return list.isEmpty ? null : list.first;
  }

  // -------------------------------------------------------------------------
  // Texto amigável
  // -------------------------------------------------------------------------

  static const weekdayShort = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
  static const weekdayLong = [
    'segunda',
    'terça',
    'quarta',
    'quinta',
    'sexta',
    'sábado',
    'domingo',
  ];
  static const _ordinals = ['1ª', '2ª', '3ª', '4ª', '5ª'];

  /// Ex.: "Toda segunda", "Seg, Qua e Sex", "Todo dia 05".
  String describe(DateTime anchor) {
    var base = '';
    switch (type) {
      case RecurrenceType.none:
        return 'Não repete';
      case RecurrenceType.daily:
        base = 'Todos os dias';
      case RecurrenceType.weekdays:
        final sorted = weekdays.toList()..sort();
        if (sorted.length == 5 && !sorted.contains(6) && !sorted.contains(7)) {
          base = 'De segunda a sexta';
        } else if (sorted.length == 7) {
          base = 'Todos os dias';
        } else {
          final names = sorted.map((d) => weekdayShort[d - 1]).toList();
          base = names.length <= 1
              ? names.join()
              : '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';
        }
      case RecurrenceType.weekly:
        final day = weekdayLong[anchor.weekday - 1];
        base = anchor.weekday >= 6 ? 'Todo $day' : 'Toda $day';
      case RecurrenceType.everyNDays:
        base = 'A cada $interval dias';
      case RecurrenceType.monthlyDay:
        base = 'Todo dia ${anchor.day.toString().padLeft(2, '0')} do mês';
      case RecurrenceType.monthlyWeekday:
        final nth = _ordinals[((anchor.day - 1) ~/ 7).clamp(0, 4)];
        final day = weekdayLong[anchor.weekday - 1];
        base = 'Todo mês na $nth $day';
    }
    if (endDate != null) {
      final d = endDate!;
      base += ' até ${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}/${d.year}';
    } else if (maxOccurrences != null) {
      base += ' ($maxOccurrences vezes)';
    }
    return base;
  }

  // -------------------------------------------------------------------------
  // Serialização (guardado como JSON no banco local)
  // -------------------------------------------------------------------------

  Map<String, dynamic> toJson() => {
    'type': type.name,
    if (weekdays.isNotEmpty) 'weekdays': weekdays.toList()..sort(),
    'interval': interval,
    if (endDate != null) 'endDate': endDate!.toIso8601String(),
    if (maxOccurrences != null) 'maxOccurrences': maxOccurrences,
  };

  String encode() => jsonEncode(toJson());

  static ReminderRecurrence decode(String? raw) {
    if (raw == null || raw.isEmpty) return none;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return ReminderRecurrence(
        type: RecurrenceType.values.firstWhere(
          (t) => t.name == map['type'],
          orElse: () => RecurrenceType.none,
        ),
        weekdays: ((map['weekdays'] as List?) ?? const [])
            .map((e) => e as int)
            .toSet(),
        interval: (map['interval'] as int?) ?? 2,
        endDate: map['endDate'] == null
            ? null
            : DateTime.tryParse(map['endDate'] as String),
        maxOccurrences: map['maxOccurrences'] as int?,
      );
    } catch (_) {
      return none;
    }
  }
}
