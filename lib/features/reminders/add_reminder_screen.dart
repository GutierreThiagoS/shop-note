import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../domain/entities/reminder.dart';
import '../../providers/providers.dart';
import 'widgets/product_picker_sheet.dart';
import 'widgets/reminder_ui.dart';

/// Cadastro/edição de uma tarefa da agenda: lembrete, pedido agendado,
/// visita ou checklist, com repetição e aviso antecipado.
class AddReminderScreen extends ConsumerStatefulWidget {
  const AddReminderScreen({
    super.key,
    this.existingReminder,
    this.initialKind,
    this.initialItems = const [],
    this.initialDate,
    this.isDuplicate = false,
  });

  final Reminder? existingReminder;
  final ReminderKind? initialKind;
  final List<ReminderOrderItem> initialItems;
  final DateTime? initialDate;

  /// [existingReminder] é uma cópia nova (ação "Duplicar").
  final bool isDuplicate;

  @override
  ConsumerState<AddReminderScreen> createState() => _AddReminderScreenState();
}

enum _MonthlyMode { dayOfMonth, weekdayOfMonth }

enum _EndMode { never, onDate, afterCount }

class _AddReminderScreenState extends ConsumerState<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _clientController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  final _checklistInput = TextEditingController();

  late ReminderKind _kind;
  late DateTime _date;
  late TimeOfDay _time;
  late bool _notificationEnabled;
  late int _advanceMinutes;
  late List<ReminderOrderItem> _items;
  late List<ChecklistItem> _checklist;

  // Repetição
  late RecurrenceType _recurrenceType;
  late Set<int> _weekdays;
  late int _interval;
  late _MonthlyMode _monthlyMode;
  late _EndMode _endMode;
  DateTime? _endDate;
  int _maxOccurrences = 10;

  bool _saving = false;

  bool get _isEditing =>
      widget.existingReminder != null && !widget.isDuplicate;

  static const _advanceOptions = [0, 15, 30, 60, 1440];

  @override
  void initState() {
    super.initState();
    final e = widget.existingReminder;
    _kind = e?.kind ?? widget.initialKind ?? ReminderKind.simple;
    _titleController = TextEditingController(
      text: e?.title ?? _defaultTitle(),
    );
    _notesController = TextEditingController(text: e?.notes ?? '');
    _clientController = TextEditingController(text: e?.clientName ?? '');
    _addressController = TextEditingController(text: e?.address ?? '');
    _phoneController = TextEditingController(text: e?.phone ?? '');

    final initial = e?.dateTime ?? _defaultDateTime();
    _date = DateTime(initial.year, initial.month, initial.day);
    _time = TimeOfDay(hour: initial.hour, minute: initial.minute);
    _notificationEnabled = e?.notificationEnabled ?? true;
    _advanceMinutes = e?.advanceMinutes ?? 0;
    _items = [...(e?.items ?? widget.initialItems)];
    _checklist = [...(e?.checklist ?? const <ChecklistItem>[])];

    final rec = e?.recurrence ?? ReminderRecurrence.none;
    _recurrenceType = rec.type == RecurrenceType.monthlyWeekday
        ? RecurrenceType.monthlyDay
        : rec.type;
    _monthlyMode = rec.type == RecurrenceType.monthlyWeekday
        ? _MonthlyMode.weekdayOfMonth
        : _MonthlyMode.dayOfMonth;
    _weekdays = rec.weekdays.isEmpty ? {_date.weekday} : {...rec.weekdays};
    _interval = rec.interval < 2 ? 2 : rec.interval;
    _endDate = rec.endDate;
    _maxOccurrences = rec.maxOccurrences ?? 10;
    _endMode = rec.endDate != null
        ? _EndMode.onDate
        : rec.maxOccurrences != null
        ? _EndMode.afterCount
        : _EndMode.never;
  }

  String _defaultTitle() {
    if (widget.initialItems.length == 1) {
      return 'Comprar ${widget.initialItems.first.name}';
    }
    if (widget.initialItems.isNotEmpty) return 'Pedido agendado';
    return '';
  }

  DateTime _defaultDateTime() {
    final now = DateTime.now();
    final base = widget.initialDate;
    if (base != null && !isSameDay(base, now)) {
      return DateTime(base.year, base.month, base.day, 9);
    }
    // Próxima hora cheia.
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _clientController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _checklistInput.dispose();
    super.dispose();
  }

  DateTime get _combinedDateTime =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  ReminderRecurrence get _recurrence {
    var type = _recurrenceType;
    if (type == RecurrenceType.monthlyDay &&
        _monthlyMode == _MonthlyMode.weekdayOfMonth) {
      type = RecurrenceType.monthlyWeekday;
    }
    if (type == RecurrenceType.none) return ReminderRecurrence.none;
    return ReminderRecurrence(
      type: type,
      weekdays: type == RecurrenceType.weekdays ? _weekdays : const {},
      interval: _interval,
      endDate: _endMode == _EndMode.onDate ? _endDate : null,
      maxOccurrences: _endMode == _EndMode.afterCount ? _maxOccurrences : null,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        // Mantém o dia da semana marcado em "Dias da semana" coerente.
        if (_weekdays.length == 1 && _weekdays.first == _date.weekday) {
          _weekdays = {picked.weekday};
        }
        _date = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _date.add(const Duration(days: 30)),
      firstDate: _date,
      lastDate: DateTime(_date.year + 5),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
        _endMode = _EndMode.onDate;
      });
    }
  }

  Future<void> _pickProducts() async {
    final result = await showProductPickerSheet(context, current: _items);
    if (result != null) setState(() => _items = result);
  }

  void _addChecklistItem() {
    final text = _checklistInput.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklist.add(ChecklistItem(text: text));
      _checklistInput.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_kind == ReminderKind.order && _items.isEmpty) {
      _snack('Adicione pelo menos um produto ao pedido.');
      return;
    }
    if (_recurrenceType == RecurrenceType.weekdays && _weekdays.isEmpty) {
      _snack('Escolha pelo menos um dia da semana.');
      return;
    }
    // Item digitado e não adicionado no checklist: adiciona ao salvar.
    if (_checklistInput.text.trim().isNotEmpty) _addChecklistItem();

    setState(() => _saving = true);
    final e = widget.existingReminder;
    String? clean(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    final newDateTime = _combinedDateTime;
    // Ao mudar a data de uma tarefa única concluída para o futuro, ela
    // volta a ficar pendente.
    final reopened =
        e != null && newDateTime != e.dateTime && newDateTime.isAfter(DateTime.now());

    final reminder = Reminder(
      id: e?.id ?? const Uuid().v4(),
      kind: _kind,
      title: _titleController.text.trim(),
      notes: clean(_notesController),
      dateTime: newDateTime,
      recurrence: _recurrence,
      advanceMinutes: _advanceMinutes,
      notificationEnabled: _notificationEnabled,
      done: (e?.done ?? false) && !reopened,
      lastCompletedAt: e?.lastCompletedAt,
      items: _kind == ReminderKind.order ? _items : const [],
      checklist: _kind == ReminderKind.checklist ? _checklist : const [],
      clientName: _kind == ReminderKind.visit ? clean(_clientController) : null,
      address: _kind == ReminderKind.visit ? clean(_addressController) : null,
      phone: _kind == ReminderKind.visit ? clean(_phoneController) : null,
    );

    if (_notificationEnabled) {
      await ref.read(notificationServiceProvider).requestPermission();
    }
    await ref.read(remindersRepositoryProvider).save(reminder);

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(_isEditing ? 'Tarefa atualizada.' : 'Tarefa agendada.'),
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // -------------------------------------------------------------------------
  // UI
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(title: _isEditing ? 'Editar tarefa' : 'Nova tarefa'),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _buildKindSelector(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Título',
                hintText: switch (_kind) {
                  ReminderKind.simple => 'Ex.: Ligar para o fornecedor',
                  ReminderKind.order => 'Ex.: Reposição mensal de limpeza',
                  ReminderKind.visit => 'Ex.: Visita — Mercado Bom Preço',
                  ReminderKind.checklist => 'Ex.: Fechamento da semana',
                },
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Informe um título'
                  : null,
            ),
            if (_kind == ReminderKind.order) ...[
              const SizedBox(height: 16),
              _buildOrderEditor(),
            ],
            if (_kind == ReminderKind.visit) ...[
              const SizedBox(height: 16),
              _buildVisitEditor(),
            ],
            if (_kind == ReminderKind.checklist) ...[
              const SizedBox(height: 16),
              _buildChecklistEditor(),
            ],
            const SizedBox(height: 16),
            _buildWhenCard(),
            const SizedBox(height: 16),
            _buildRepeatCard(),
            const SizedBox(height: 16),
            _buildNotifyCard(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Observações (opcional)',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_isEditing ? 'Salvar alterações' : 'Agendar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKindSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final k in ReminderKind.values)
          ChoiceChip(
            avatar: Icon(
              reminderKindIcon(k),
              size: 18,
              color: _kind == k
                  ? context.cs.onSecondaryContainer
                  : reminderKindColor(context, k),
            ),
            label: Text(k.label),
            selected: _kind == k,
            showCheckmark: false,
            onSelected: (_) => setState(() => _kind = k),
          ),
      ],
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: context.appColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  // ---- Pedido -------------------------------------------------------------

  Widget _buildOrderEditor() {
    final total = _items.fold<double>(0, (s, i) => s + i.subtotal);
    return _card(
      icon: Icons.shopping_basket_outlined,
      title: 'Produtos do pedido',
      trailing: _items.isEmpty
          ? null
          : Text(
              formatMoney(total),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: context.cs.primary,
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'No dia agendado você recebe um aviso e, com um toque, '
                'todos estes produtos vão para o carrinho.',
                style: TextStyle(color: context.appColors.muted, fontSize: 13),
              ),
            ),
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _items[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '${formatMoney(_items[i].unitPrice)} / ${_items[i].unit}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.appColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  QuantityStepper(
                    quantity: _items[i].quantity,
                    onChanged: (v) => setState(() {
                      if (v <= 0) {
                        _items.removeAt(i);
                      } else {
                        _items[i] = _items[i].copyWith(quantity: v);
                      }
                    }),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: _pickProducts,
            icon: const Icon(Icons.add),
            label: Text(
              _items.isEmpty ? 'Adicionar produtos' : 'Adicionar ou alterar',
            ),
          ),
        ],
      ),
    );
  }

  // ---- Visita -------------------------------------------------------------

  Widget _buildVisitEditor() {
    return _card(
      icon: Icons.storefront_outlined,
      title: 'Dados da visita',
      child: Column(
        children: [
          TextFormField(
            controller: _clientController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Cliente',
              prefixIcon: Icon(Icons.business_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Endereço',
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Telefone / WhatsApp',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Checklist ----------------------------------------------------------

  Widget _buildChecklistEditor() {
    return _card(
      icon: Icons.checklist,
      title: 'Itens do checklist',
      child: Column(
        children: [
          for (var i = 0; i < _checklist.length; i++)
            Row(
              children: [
                Icon(
                  Icons.check_box_outline_blank,
                  size: 20,
                  color: context.appColors.muted,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_checklist[i].text)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _checklist.removeAt(i)),
                ),
              ],
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _checklistInput,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Novo item',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _addChecklistItem(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                icon: const Icon(Icons.add),
                onPressed: _addChecklistItem,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Data e hora --------------------------------------------------------

  Widget _buildWhenCard() {
    return _card(
      icon: Icons.event_outlined,
      title: _recurrenceType == RecurrenceType.none ? 'Quando' : 'Começa em',
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(formatDayLabel(_date)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.access_time, size: 18),
              label: Text(
                '${_time.hour.toString().padLeft(2, '0')}:'
                '${_time.minute.toString().padLeft(2, '0')}',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Repetição ----------------------------------------------------------

  static const _repeatOptions = [
    (RecurrenceType.none, 'Não repete'),
    (RecurrenceType.daily, 'Diário'),
    (RecurrenceType.weekdays, 'Dias da semana'),
    (RecurrenceType.weekly, 'Semanal'),
    (RecurrenceType.monthlyDay, 'Mensal'),
    (RecurrenceType.everyNDays, 'A cada X dias'),
  ];

  static const _ordinals = ['1ª', '2ª', '3ª', '4ª', '5ª'];

  Widget _buildRepeatCard() {
    final anchor = _combinedDateTime;
    final rec = _recurrence;
    final now = DateTime.now();
    final preview = rec.isRecurring
        ? rec.occurrencesBetween(
            anchor,
            anchor.isAfter(now) ? anchor : now,
            now.add(const Duration(days: 400)),
            limit: 4,
          )
        : const <DateTime>[];
    final nth = _ordinals[((_date.day - 1) ~/ 7).clamp(0, 4)];
    final weekdayName =
        ReminderRecurrence.weekdayShort[_date.weekday - 1].toLowerCase();

    return _card(
      icon: Icons.repeat,
      title: 'Repetir',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (type, label) in _repeatOptions)
                ChoiceChip(
                  label: Text(label),
                  selected: _recurrenceType == type,
                  onSelected: (_) => setState(() => _recurrenceType = type),
                ),
            ],
          ),
          if (_recurrenceType == RecurrenceType.weekdays) ...[
            const SizedBox(height: 14),
            _WeekdayPicker(
              selected: _weekdays,
              onChanged: (v) => setState(() => _weekdays = v),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('Seg a Sex'),
                  onPressed: () => setState(() => _weekdays = {1, 2, 3, 4, 5}),
                ),
                ActionChip(
                  label: const Text('Fim de semana'),
                  onPressed: () => setState(() => _weekdays = {6, 7}),
                ),
              ],
            ),
          ],
          if (_recurrenceType == RecurrenceType.monthlyDay) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<_MonthlyMode>(
                segments: [
                  ButtonSegment(
                    value: _MonthlyMode.dayOfMonth,
                    label: Text(
                      'Todo dia ${_date.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                  ButtonSegment(
                    value: _MonthlyMode.weekdayOfMonth,
                    label: Text('Toda $nth $weekdayName'),
                  ),
                ],
                selected: {_monthlyMode},
                onSelectionChanged: (v) =>
                    setState(() => _monthlyMode = v.first),
              ),
            ),
          ],
          if (_recurrenceType == RecurrenceType.everyNDays) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Text('A cada'),
                const SizedBox(width: 8),
                QuantityStepper(
                  quantity: _interval,
                  onChanged: (v) => setState(() => _interval = v < 2 ? 2 : v),
                ),
                const SizedBox(width: 8),
                const Text('dias'),
              ],
            ),
          ],
          if (_recurrenceType != RecurrenceType.none) ...[
            const SizedBox(height: 16),
            Text(
              'Termina',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.appColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Nunca'),
                  selected: _endMode == _EndMode.never,
                  onSelected: (_) => setState(() => _endMode = _EndMode.never),
                ),
                ChoiceChip(
                  label: Text(
                    _endMode == _EndMode.onDate && _endDate != null
                        ? 'Em ${formatFullDate(_endDate!)}'
                        : 'Em uma data',
                  ),
                  selected: _endMode == _EndMode.onDate,
                  onSelected: (_) => _pickEndDate(),
                ),
                ChoiceChip(
                  label: const Text('Após X vezes'),
                  selected: _endMode == _EndMode.afterCount,
                  onSelected: (_) =>
                      setState(() => _endMode = _EndMode.afterCount),
                ),
                if (_endMode == _EndMode.afterCount)
                  QuantityStepper(
                    quantity: _maxOccurrences,
                    onChanged: (v) =>
                        setState(() => _maxOccurrences = v < 1 ? 1 : v),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.cs.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rec.describe(anchor),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Próximas: '
                      '${preview.map(formatDayLabel).join(' · ')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.appColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---- Aviso --------------------------------------------------------------

  Widget _buildNotifyCard() {
    return _card(
      icon: Icons.notifications_outlined,
      title: 'Aviso',
      trailing: Switch(
        value: _notificationEnabled,
        onChanged: (v) => setState(() => _notificationEnabled = v),
      ),
      child: _notificationEnabled
          ? Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _advanceOptions)
                  ChoiceChip(
                    label: Text(advanceLabel(m)),
                    selected: _advanceMinutes == m,
                    onSelected: (_) => setState(() => _advanceMinutes = m),
                  ),
              ],
            )
          : Text(
              'Sem notificação — a tarefa só aparece na agenda.',
              style: TextStyle(color: context.appColors.muted, fontSize: 13),
            ),
    );
  }
}

/// Seletor de dias da semana (D S T Q Q S S).
class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({required this.selected, required this.onChanged});

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  // Domingo primeiro, como no calendário brasileiro.
  static const _order = [7, 1, 2, 3, 4, 5, 6];
  static const _letters = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          _dayButton(cs, _order[i], _letters[i]),
      ],
    );
  }

  Widget _dayButton(ColorScheme cs, int day, String letter) {
    final on = selected.contains(day);
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () {
        final next = {...selected};
        if (on) {
          next.remove(day);
        } else {
          next.add(day);
        }
        onChanged(next);
      },
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? cs.primary : null,
          shape: BoxShape.circle,
          border: Border.all(color: on ? cs.primary : cs.outlineVariant),
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: on ? cs.onPrimary : cs.onSurface,
          ),
        ),
      ),
    );
  }
}
