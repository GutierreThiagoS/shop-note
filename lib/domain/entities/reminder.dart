import 'dart:convert';

import 'reminder_recurrence.dart';

export 'reminder_recurrence.dart';

/// Tipo de tarefa da agenda.
enum ReminderKind {
  /// Lembrete simples (título + observação).
  simple,

  /// Pedido agendado: uma lista de produtos que vai para o carrinho.
  order,

  /// Visita ou compromisso com cliente.
  visit,

  /// Tarefa com checklist.
  checklist,
}

extension ReminderKindX on ReminderKind {
  String get label => switch (this) {
    ReminderKind.simple => 'Lembrete',
    ReminderKind.order => 'Pedido agendado',
    ReminderKind.visit => 'Visita',
    ReminderKind.checklist => 'Checklist',
  };

  String get description => switch (this) {
    ReminderKind.simple => 'Um aviso simples na data e hora escolhidas',
    ReminderKind.order => 'Lista de produtos que vai para o carrinho',
    ReminderKind.visit => 'Compromisso com cliente, com endereço',
    ReminderKind.checklist => 'Tarefa com itens para marcar',
  };
}

/// Um produto dentro de um pedido agendado. Guarda uma "foto" do nome,
/// código e preço no momento em que foi adicionado.
class ReminderOrderItem {
  const ReminderOrderItem({
    required this.productId,
    required this.name,
    required this.sku,
    required this.unitPrice,
    required this.unit,
    required this.quantity,
  });

  final String productId;
  final String name;
  final String sku;
  final double unitPrice;
  final String unit;
  final int quantity;

  double get subtotal => unitPrice * quantity;

  ReminderOrderItem copyWith({int? quantity}) => ReminderOrderItem(
    productId: productId,
    name: name,
    sku: sku,
    unitPrice: unitPrice,
    unit: unit,
    quantity: quantity ?? this.quantity,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'sku': sku,
    'unitPrice': unitPrice,
    'unit': unit,
    'quantity': quantity,
  };

  factory ReminderOrderItem.fromJson(Map<String, dynamic> json) {
    return ReminderOrderItem(
      productId: json['productId'] as String,
      name: json['name'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      unit: json['unit'] as String? ?? 'un',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Um item de checklist.
class ChecklistItem {
  const ChecklistItem({required this.text, this.done = false});

  final String text;
  final bool done;

  ChecklistItem copyWith({String? text, bool? done}) =>
      ChecklistItem(text: text ?? this.text, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'text': text, 'done': done};

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
    text: json['text'] as String? ?? '',
    done: json['done'] as bool? ?? false,
  );
}

/// Um lembrete/tarefa da agenda, que pode disparar notificações locais e
/// se repetir (diário, dias da semana, mensal...).
class Reminder {
  final String id;
  final ReminderKind kind;
  final String title;
  final String? notes;

  /// Primeira ocorrência (data + hora). Para tarefas repetidas, o horário
  /// daqui vale para todas as ocorrências.
  final DateTime dateTime;
  final ReminderRecurrence recurrence;

  /// Avisar X minutos antes (0 = na hora).
  final int advanceMinutes;
  final bool notificationEnabled;

  /// Concluído (tarefa única), ou tarefa repetida encerrada de vez.
  final bool done;

  /// Para tarefas repetidas: data/hora da última ocorrência concluída. A
  /// "próxima" ocorrência é sempre a primeira depois desta.
  final DateTime? lastCompletedAt;

  /// Pedido agendado: produtos e quantidades.
  final List<ReminderOrderItem> items;

  /// Checklist: itens para marcar.
  final List<ChecklistItem> checklist;

  /// Visita: cliente, endereço e telefone.
  final String? clientName;
  final String? address;
  final String? phone;

  const Reminder({
    required this.id,
    this.kind = ReminderKind.simple,
    required this.title,
    this.notes,
    required this.dateTime,
    this.recurrence = ReminderRecurrence.none,
    this.advanceMinutes = 0,
    this.notificationEnabled = true,
    this.done = false,
    this.lastCompletedAt,
    this.items = const [],
    this.checklist = const [],
    this.clientName,
    this.address,
    this.phone,
  });

  /// Base dos ids de notificação deste lembrete. Cada ocorrência agendada
  /// usa `notificationIdBase + n` (n de 0 a 15; o 15 é o "adiar").
  int get notificationIdBase => (id.hashCode & 0x07FFFFFF) * 16;

  /// Id usado pelas versões antigas do app (uma notificação por lembrete).
  int get legacyNotificationId => id.hashCode & 0x7fffffff;

  bool get isRecurring => recurrence.isRecurring;

  double get orderTotal => items.fold(0, (sum, i) => sum + i.subtotal);

  int get checklistDoneCount => checklist.where((c) => c.done).length;

  /// Próxima ocorrência pendente. Para tarefas únicas é a própria data
  /// (mesmo no passado, aí ela está "atrasada"); para tarefas repetidas, a
  /// primeira ocorrência a partir de hoje que ainda não foi concluída.
  /// `null` quando não há mais nada pendente.
  DateTime? nextOccurrence([DateTime? now]) {
    if (done) return null;
    if (!isRecurring) return dateTime;

    final reference = now ?? DateTime.now();
    var after = DateTime(
      reference.year,
      reference.month,
      reference.day,
    ).subtract(const Duration(minutes: 1));
    if (lastCompletedAt != null && lastCompletedAt!.isAfter(after)) {
      after = lastCompletedAt!;
    }
    return recurrence.nextAfter(dateTime, after);
  }

  /// Atrasado: tarefa única, não concluída e com a data no passado.
  bool get isOverdue =>
      !done && !isRecurring && dateTime.isBefore(DateTime.now());

  bool get isPast => dateTime.isBefore(DateTime.now());

  /// Verdadeiro se acontece no dia [day].
  bool occursOn(DateTime day) => recurrence.occursOn(dateTime, day);

  /// Verdadeiro se a ocorrência [occurrence] já foi concluída.
  bool isOccurrenceDone(DateTime occurrence) {
    if (done) return true;
    if (!isRecurring) return false;
    return lastCompletedAt != null && !occurrence.isAfter(lastCompletedAt!);
  }

  Reminder copyWith({
    String? id,
    ReminderKind? kind,
    String? title,
    String? notes,
    DateTime? dateTime,
    ReminderRecurrence? recurrence,
    int? advanceMinutes,
    bool? notificationEnabled,
    bool? done,
    DateTime? lastCompletedAt,
    bool clearLastCompletedAt = false,
    List<ReminderOrderItem>? items,
    List<ChecklistItem>? checklist,
    String? clientName,
    String? address,
    String? phone,
  }) {
    return Reminder(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      dateTime: dateTime ?? this.dateTime,
      recurrence: recurrence ?? this.recurrence,
      advanceMinutes: advanceMinutes ?? this.advanceMinutes,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      done: done ?? this.done,
      lastCompletedAt: clearLastCompletedAt
          ? null
          : (lastCompletedAt ?? this.lastCompletedAt),
      items: items ?? this.items,
      checklist: checklist ?? this.checklist,
      clientName: clientName ?? this.clientName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
    );
  }

  // -------------------------------------------------------------------------
  // Serialização das listas (guardadas como JSON no banco local)
  // -------------------------------------------------------------------------

  static String? encodeItems(List<ReminderOrderItem> items) =>
      items.isEmpty ? null : jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ReminderOrderItem> decodeItems(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => ReminderOrderItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String? encodeChecklist(List<ChecklistItem> items) =>
      items.isEmpty ? null : jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ChecklistItem> decodeChecklist(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
