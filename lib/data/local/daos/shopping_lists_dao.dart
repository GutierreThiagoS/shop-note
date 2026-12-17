import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/shopping_lists_table.dart';

part 'shopping_lists_dao.g.dart';

/// Acesso às listas de compras e seus itens no banco local.
@DriftAccessor(tables: [ShoppingListsTable, ShoppingListItemsTable])
class ShoppingListsDao extends DatabaseAccessor<AppDatabase>
    with _$ShoppingListsDaoMixin {
  ShoppingListsDao(super.db);

  Stream<List<ShoppingListRow>> watchLists() {
    return (select(shoppingListsTable)..orderBy([
          (t) => OrderingTerm.asc(t.position),
          (t) => OrderingTerm.desc(t.updatedAt),
        ]))
        .watch();
  }

  Future<ShoppingListRow?> findList(String id) {
    return (select(
      shoppingListsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Todos os itens de todas as listas (para os resumos da tela inicial).
  Stream<List<ShoppingListItemRow>> watchAllItems() {
    return select(shoppingListItemsTable).watch();
  }

  Stream<List<ShoppingListItemRow>> watchItems(String listId) {
    return (select(shoppingListItemsTable)
          ..where((t) => t.listId.equals(listId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.position),
            (t) => OrderingTerm.asc(t.createdAt),
          ]))
        .watch();
  }

  Future<List<ShoppingListItemRow>> getItems(String listId) {
    return (select(
      shoppingListItemsTable,
    )..where((t) => t.listId.equals(listId))).get();
  }

  Future<void> upsertList(ShoppingListRowCompanion list) {
    return into(shoppingListsTable).insertOnConflictUpdate(list);
  }

  Future<void> upsertItem(ShoppingListItemRowCompanion item) {
    return into(shoppingListItemsTable).insertOnConflictUpdate(item);
  }

  Future<void> touchList(String listId) {
    return (update(shoppingListsTable)..where((t) => t.id.equals(listId)))
        .write(ShoppingListRowCompanion(updatedAt: Value(DateTime.now())));
  }

  Future<void> setChecked(String itemId, bool checked) {
    return (update(shoppingListItemsTable)
          ..where((t) => t.id.equals(itemId)))
        .write(ShoppingListItemRowCompanion(checked: Value(checked)));
  }

  Future<void> uncheckAll(String listId) {
    return (update(shoppingListItemsTable)
          ..where((t) => t.listId.equals(listId)))
        .write(const ShoppingListItemRowCompanion(checked: Value(false)));
  }

  Future<void> deleteItem(String itemId) {
    return (delete(
      shoppingListItemsTable,
    )..where((t) => t.id.equals(itemId))).go();
  }

  Future<void> deleteCheckedItems(String listId) {
    return (delete(shoppingListItemsTable)..where(
          (t) => t.listId.equals(listId) & t.checked.equals(true),
        ))
        .go();
  }

  Future<void> deleteList(String listId) {
    return transaction(() async {
      await (delete(
        shoppingListItemsTable,
      )..where((t) => t.listId.equals(listId))).go();
      await (delete(
        shoppingListsTable,
      )..where((t) => t.id.equals(listId))).go();
    });
  }

  Future<int> nextItemPosition(String listId) async {
    final max = shoppingListItemsTable.position.max();
    final query = selectOnly(shoppingListItemsTable)
      ..addColumns([max])
      ..where(shoppingListItemsTable.listId.equals(listId));
    final value = await query.map((row) => row.read(max)).getSingleOrNull();
    return (value ?? -1) + 1;
  }
}
