import 'package:drift/drift.dart';

/// Tabela de pedidos já finalizados a partir do carrinho ("carrinhos
/// fechados"). Cada linha é um pedido, com o total já calculado no
/// momento em que o usuário tocou em "Finalizar pedido".
@DataClassName('OrderRow')
class OrdersTable extends Table {
  @override
  String get tableName => 'orders';

  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get total => real()();

  @override
  Set<Column> get primaryKey => {id};
}
