import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/shopping_list.dart';
import '../../../providers/providers.dart';

final shoppingListsProvider = StreamProvider<List<ShoppingList>>((ref) {
  return ref.watch(shoppingListsRepositoryProvider).watchLists();
});

final allListItemsProvider = StreamProvider<List<ShoppingListItem>>((ref) {
  return ref.watch(shoppingListsRepositoryProvider).watchAllItems();
});

/// Listas com os seus itens (cards da tela inicial).
final listSummariesProvider = Provider<AsyncValue<List<ShoppingListSummary>>>((
  ref,
) {
  final lists = ref.watch(shoppingListsProvider);
  final items = ref.watch(allListItemsProvider);
  if (lists.isLoading || items.isLoading) return const AsyncValue.loading();
  if (lists.hasError) {
    return AsyncValue.error(lists.error!, lists.stackTrace ?? StackTrace.current);
  }
  final byList = <String, List<ShoppingListItem>>{};
  for (final i in items.value ?? const <ShoppingListItem>[]) {
    byList.putIfAbsent(i.listId, () => []).add(i);
  }
  return AsyncValue.data([
    for (final l in lists.value ?? const <ShoppingList>[])
      ShoppingListSummary(list: l, items: byList[l.id] ?? const []),
  ]);
});

final shoppingListByIdProvider = Provider.family<AsyncValue<ShoppingList?>, String>(
  (ref, id) {
    return ref.watch(shoppingListsProvider).whenData((lists) {
      for (final l in lists) {
        if (l.id == id) return l;
      }
      return null;
    });
  },
);

final listItemsProvider = StreamProvider.autoDispose
    .family<List<ShoppingListItem>, String>((ref, listId) {
      return ref.watch(shoppingListsRepositoryProvider).watchItems(listId);
    });
