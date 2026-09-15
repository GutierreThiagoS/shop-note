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

  @override
  Set<Column> get primaryKey => {id};
}
