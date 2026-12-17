import 'package:drift/drift.dart';

/// Tabela de lembretes/compromissos da agenda.
@DataClassName('ReminderRow')
class RemindersTable extends Table {
  @override
  String get tableName => 'reminders';

  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get notes => text().nullable()();
  // Chamado de "scheduledAt" (e não "dateTime") porque "dateTime" é o nome
  // do próprio método do Drift usado para declarar colunas desse tipo —
  // usá-lo também como nome de coluna gera conflito de nome.
  DateTimeColumn get scheduledAt => dateTime()();
  BoolColumn get notificationEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();

  // ---- v4: tipos de tarefa e repetição ------------------------------------

  /// Tipo da tarefa (nome do enum ReminderKind: simple, order, visit,
  /// checklist).
  TextColumn get kind => text().withDefault(const Constant('simple'))();

  /// Regra de repetição em JSON (ver ReminderRecurrence). Nulo = não repete.
  TextColumn get recurrenceJson => text().nullable()();

  /// Avisar X minutos antes.
  IntColumn get advanceMinutes => integer().withDefault(const Constant(0))();

  /// Última ocorrência concluída (tarefas repetidas).
  DateTimeColumn get lastCompletedAt => dateTime().nullable()();

  /// Produtos do pedido agendado, em JSON.
  TextColumn get itemsJson => text().nullable()();

  /// Itens do checklist, em JSON.
  TextColumn get checklistJson => text().nullable()();

  /// Dados da visita.
  TextColumn get clientName => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get phone => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
