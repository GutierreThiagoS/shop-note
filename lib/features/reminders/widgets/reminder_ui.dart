import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/reminder.dart';
import '../../../providers/providers.dart';
import '../add_reminder_screen.dart';
import '../providers/reminders_providers.dart';

// ---------------------------------------------------------------------------
// Aparência por tipo de tarefa
// ---------------------------------------------------------------------------

IconData reminderKindIcon(ReminderKind kind) => switch (kind) {
  ReminderKind.simple => Icons.notifications_active_outlined,
  ReminderKind.order => Icons.shopping_cart_checkout,
  ReminderKind.visit => Icons.place_outlined,
  ReminderKind.checklist => Icons.checklist_rtl,
};

Color reminderKindColor(BuildContext context, ReminderKind kind) =>
    switch (kind) {
      ReminderKind.simple => context.appColors.warning,
      ReminderKind.order => context.cs.primary,
      ReminderKind.visit => context.cs.tertiary,
      ReminderKind.checklist => context.appColors.success,
    };

class ReminderKindBadge extends StatelessWidget {
  const ReminderKindBadge({super.key, required this.kind, this.size = 40});

  final ReminderKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = reminderKindColor(context, kind);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(reminderKindIcon(kind), color: color, size: size * 0.55),
    );
  }
}

// ---------------------------------------------------------------------------
// Datas (nomes em português sem depender de dados de locale do intl)
// ---------------------------------------------------------------------------

const kMonthNames = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String formatShortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

String formatFullDate(DateTime d) => '${formatShortDate(d)}/${d.year}';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Hoje", "Amanhã", "Ontem" ou "Qui, 18/12".
String formatDayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Hoje';
  if (diff == 1) return 'Amanhã';
  if (diff == -1) return 'Ontem';
  final weekday = ReminderRecurrence.weekdayShort[d.weekday - 1];
  final sameYear = d.year == now.year;
  return '$weekday, ${sameYear ? formatShortDate(d) : formatFullDate(d)}';
}

String advanceLabel(int minutes) {
  if (minutes <= 0) return 'Na hora';
  if (minutes < 60) return '$minutes min antes';
  if (minutes < 1440) return '${minutes ~/ 60} h antes';
  final days = minutes ~/ 1440;
  return days == 1 ? '1 dia antes' : '$days dias antes';
}

final _currency = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
String formatMoney(double value) => _currency.format(value);

/// Resumo curto do conteúdo da tarefa (para listas).
String? reminderSummary(Reminder r) {
  switch (r.kind) {
    case ReminderKind.order:
      if (r.items.isEmpty) return null;
      return '${r.items.length} produto(s) · ${formatMoney(r.orderTotal)}';
    case ReminderKind.checklist:
      if (r.checklist.isEmpty) return null;
      return '${r.checklistDoneCount}/${r.checklist.length} itens';
    case ReminderKind.visit:
      final parts = [
        if (r.clientName?.isNotEmpty == true) r.clientName!,
        if (r.address?.isNotEmpty == true) r.address!,
      ];
      return parts.isEmpty ? null : parts.join(' · ');
    case ReminderKind.simple:
      break;
  }
  return r.notes?.isNotEmpty == true ? r.notes : null;
}

// ---------------------------------------------------------------------------
// Criação de tarefa: escolher o tipo e abrir o formulário
// ---------------------------------------------------------------------------

Future<void> startNewReminder(
  BuildContext context, {
  ReminderKind? kind,
  List<ReminderOrderItem> initialItems = const [],
  DateTime? initialDate,
}) async {
  final chosen =
      kind ??
      await showModalBottomSheet<ReminderKind>(
        context: context,
        // Deixa a janela crescer até a altura que precisar (antes ela era
        // limitada a ~metade da tela e o último item "estourava").
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => const _KindPickerSheet(),
      );
  if (chosen == null || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => AddReminderScreen(
        initialKind: chosen,
        initialItems: initialItems,
        initialDate: initialDate,
      ),
    ),
  );
}

class _KindPickerSheet extends StatelessWidget {
  const _KindPickerSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                'O que você quer agendar?',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            for (final kind in ReminderKind.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: ReminderKindBadge(kind: kind),
                    title: Text(
                      kind.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(kind.description),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(context, kind),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Item de lista da agenda
// ---------------------------------------------------------------------------

class AgendaTile extends ConsumerWidget {
  const AgendaTile({
    super.key,
    required this.entry,
    this.showDate = false,
  });

  final AgendaEntry entry;

  /// Mostrar a data junto com o horário (listas que misturam dias).
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = entry.reminder;
    final done = entry.isDone;
    final overdue = entry.isOverdue;
    final colors = context.appColors;
    final summary = reminderSummary(r);

    final when = showDate
        ? '${formatDayLabel(entry.at)} · ${formatTime(entry.at)}'
        : formatTime(entry.at);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/reminders/${r.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
            child: Row(
              children: [
                ReminderKindBadge(kind: r.kind),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          decoration: done ? TextDecoration.lineThrough : null,
                          color: done ? colors.muted : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            overdue ? Icons.error_outline : Icons.schedule,
                            size: 14,
                            color: overdue ? context.cs.error : colors.muted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              overdue ? 'Atrasado · $when' : when,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: overdue ? context.cs.error : colors.muted,
                                fontWeight: overdue ? FontWeight.w600 : null,
                              ),
                            ),
                          ),
                          if (r.isRecurring) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.repeat, size: 14, color: colors.muted),
                          ],
                        ],
                      ),
                      if (summary != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: colors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: done ? 'Reabrir' : 'Concluir',
                  icon: Icon(
                    done ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: done ? colors.success : colors.muted,
                  ),
                  onPressed: () async {
                    final repo = ref.read(remindersRepositoryProvider);
                    if (done) {
                      // Só tarefas únicas podem ser reabertas pela lista.
                      if (!r.isRecurring || r.done) await repo.reopen(r);
                    } else {
                      await repo.completeOccurrence(r, entry.at);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyAgenda extends StatelessWidget {
  const EmptyAgenda({super.key, required this.message, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Icon(
            icon ?? Icons.event_available_outlined,
            size: 56,
            color: context.appColors.muted.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.appColors.muted),
          ),
        ],
      ),
    );
  }
}
