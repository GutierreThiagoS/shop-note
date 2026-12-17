import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/reminder.dart';
import 'providers/reminders_providers.dart';
import 'widgets/reminder_ui.dart';

enum _AgendaFilter { upcoming, today, overdue, done, all }

extension on _AgendaFilter {
  String get label => switch (this) {
    _AgendaFilter.upcoming => 'Próximos',
    _AgendaFilter.today => 'Hoje',
    _AgendaFilter.overdue => 'Atrasados',
    _AgendaFilter.done => 'Concluídos',
    _AgendaFilter.all => 'Todos',
  };
}

/// Agenda: lista (com filtros) ou calendário mensal com as tarefas do dia.
class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  bool _calendarMode = false;
  _AgendaFilter _filter = _AgendaFilter.upcoming;
  late DateTime _month;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await confirmAndExitApp(context);
      },
      child: Scaffold(
        appBar: AppTopBar(
          title: 'Agenda',
          actions: [
            IconButton(
              tooltip: 'Notificações',
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => context.push('/notifications'),
            ),
            IconButton(
              tooltip: _calendarMode ? 'Ver em lista' : 'Ver calendário',
              icon: Icon(
                _calendarMode
                    ? Icons.view_agenda_outlined
                    : Icons.calendar_month_outlined,
              ),
              onPressed: () => setState(() => _calendarMode = !_calendarMode),
            ),
          ],
        ),
        body: remindersAsync.when(
          data: (reminders) => _calendarMode
              ? _buildCalendar(reminders)
              : _buildList(reminders),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Erro: $error')),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => startNewReminder(
            context,
            initialDate: _calendarMode ? _selectedDay : null,
          ),
          icon: const Icon(Icons.add),
          label: const Text('Nova tarefa'),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Lista
  // -------------------------------------------------------------------------

  Widget _buildList(List<Reminder> reminders) {
    final now = DateTime.now();
    final overdueCount = reminders.where((r) => r.isOverdue).length;

    var entries = <AgendaEntry>[];
    switch (_filter) {
      case _AgendaFilter.upcoming:
        entries = upcomingAgenda(reminders);
      case _AgendaFilter.today:
        entries = agendaForDay(reminders, now);
      case _AgendaFilter.overdue:
        entries =
            reminders
                .where((r) => r.isOverdue)
                .map((r) => AgendaEntry(reminder: r, at: r.dateTime))
                .toList()
              ..sort((a, b) => a.at.compareTo(b.at));
      case _AgendaFilter.done:
        entries =
            reminders
                .where((r) => r.done || r.lastCompletedAt != null)
                .map(
                  (r) => AgendaEntry(
                    reminder: r,
                    at: r.lastCompletedAt ?? r.dateTime,
                  ),
                )
                .toList()
              ..sort((a, b) => b.at.compareTo(a.at));
      case _AgendaFilter.all:
        entries =
            reminders
                .map(
                  (r) => AgendaEntry(
                    reminder: r,
                    at: r.nextOccurrence(now) ?? r.lastCompletedAt ?? r.dateTime,
                  ),
                )
                .toList()
              ..sort((a, b) => a.at.compareTo(b.at));
    }

    final children = <Widget>[];
    if (entries.isEmpty) {
      children.add(
        EmptyAgenda(
          message: switch (_filter) {
            _AgendaFilter.upcoming =>
              'Nada agendado.\nToque em "Nova tarefa" para criar a primeira.',
            _AgendaFilter.today => 'Nenhuma tarefa para hoje. 🎉',
            _AgendaFilter.overdue => 'Nenhuma tarefa atrasada.',
            _AgendaFilter.done => 'Nenhuma tarefa concluída ainda.',
            _AgendaFilter.all => 'Nenhuma tarefa cadastrada.',
          },
        ),
      );
    } else if (_filter == _AgendaFilter.upcoming) {
      // Agrupa por dia: "Hoje", "Amanhã", "Qui, 18/12"...
      DateTime? currentDay;
      for (final e in entries) {
        if (currentDay == null || !isSameDay(currentDay, e.at)) {
          currentDay = e.at;
          children.add(_DayHeader(label: formatDayLabel(e.at)));
        }
        children.add(AgendaTile(entry: e));
      }
    } else {
      final showDate = _filter != _AgendaFilter.today;
      children.addAll(entries.map((e) => AgendaTile(entry: e, showDate: showDate)));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _AgendaFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      f == _AgendaFilter.overdue && overdueCount > 0
                          ? '${f.label} ($overdueCount)'
                          : f.label,
                    ),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Calendário
  // -------------------------------------------------------------------------

  Widget _buildCalendar(List<Reminder> reminders) {
    final dayEntries = agendaForDay(reminders, _selectedDay);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
            child: _MonthCalendar(
              month: _month,
              selectedDay: _selectedDay,
              reminders: reminders,
              onMonthChanged: (m) => setState(() => _month = m),
              onDaySelected: (d) => setState(() {
                _selectedDay = d;
                if (d.month != _month.month || d.year != _month.year) {
                  _month = DateTime(d.year, d.month);
                }
              }),
            ),
          ),
        ),
        _DayHeader(label: formatDayLabel(_selectedDay)),
        if (dayEntries.isEmpty)
          const EmptyAgenda(message: 'Nada agendado para este dia.')
        else
          ...dayEntries.map((e) => AgendaTile(entry: e)),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: context.appColors.muted,
        ),
      ),
    );
  }
}

/// Calendário mensal simples (domingo a sábado) com bolinhas coloridas
/// nos dias que têm tarefas.
class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.selectedDay,
    required this.reminders,
    required this.onMonthChanged,
    required this.onDaySelected,
  });

  final DateTime month;
  final DateTime selectedDay;
  final List<Reminder> reminders;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;

  static const _weekHeader = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final colors = context.appColors;
    final now = DateTime.now();

    // Primeira célula: domingo antes (ou igual) ao dia 1.
    final first = DateTime(month.year, month.month, 1);
    final leading = first.weekday % 7; // domingo = 0
    final gridStart = DateTime(month.year, month.month, 1 - leading);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((leading + daysInMonth) / 7).ceil();

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month - 1)),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  final today = DateTime(now.year, now.month, now.day);
                  onMonthChanged(DateTime(now.year, now.month));
                  onDaySelected(today);
                },
                child: Text(
                  '${kMonthNames[month.month - 1]} ${month.year}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        Row(
          children: [
            for (final d in _weekHeader)
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _buildDay(
                    context,
                    DateTime(
                      gridStart.year,
                      gridStart.month,
                      gridStart.day + row * 7 + col,
                    ),
                    cs,
                    colors,
                    now,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDay(
    BuildContext context,
    DateTime day,
    ColorScheme cs,
    AppColors colors,
    DateTime now,
  ) {
    final inMonth = day.month == month.month;
    final selected = isSameDay(day, selectedDay);
    final today = isSameDay(day, now);
    final kinds = <ReminderKind>[];
    for (final r in reminders) {
      if (r.occursOn(day) && !kinds.contains(r.kind)) kinds.add(r.kind);
      if (kinds.length == 3) break;
    }

    final textColor = selected
        ? cs.onPrimary
        : inMonth
        ? cs.onSurface
        : colors.muted.withValues(alpha: 0.5);

    return InkWell(
      onTap: () => onDaySelected(day),
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 46,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? cs.primary : null,
                shape: BoxShape.circle,
                border: today && !selected
                    ? Border.all(color: cs.primary, width: 1.5)
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  color: textColor,
                  fontWeight: today || selected
                      ? FontWeight.bold
                      : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final k in kinds)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: inMonth
                            ? reminderKindColor(context, k)
                            : reminderKindColor(
                                context,
                                k,
                              ).withValues(alpha: 0.4),
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
