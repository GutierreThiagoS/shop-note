import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/product.dart';
import '../../../domain/entities/product_group.dart';
import '../../../domain/entities/product_subgroup.dart';
import '../../../providers/providers.dart';

final groupsProvider = StreamProvider<List<ProductGroup>>((ref) {
  return ref.watch(catalogRepositoryProvider).watchGroups();
});

final subgroupsProvider = StreamProvider.family<List<ProductSubgroup>, String>(
  (ref, groupId) {
    return ref.watch(catalogRepositoryProvider).watchSubgroups(groupId);
  },
);

class ProductsQuery {
  final String? groupId;
  final String? subgroupId;
  final String? search;

  const ProductsQuery({this.groupId, this.subgroupId, this.search});

  @override
  bool operator ==(Object other) {
    return other is ProductsQuery &&
        other.groupId == groupId &&
        other.subgroupId == subgroupId &&
        other.search == search;
  }

  @override
  int get hashCode => Object.hash(groupId, subgroupId, search);
}

final productsProvider =
    StreamProvider.autoDispose.family<List<Product>, ProductsQuery>((
      ref,
      query,
    ) {
      return ref
          .watch(catalogRepositoryProvider)
          .watchProducts(
            groupId: query.groupId,
            subgroupId: query.subgroupId,
            search: query.search,
          );
    });

final productByIdProvider = FutureProvider.autoDispose.family<Product?, String>(
  (ref, id) {
    return ref.watch(catalogRepositoryProvider).findProductById(id);
  },
);

final lastSyncAtProvider = StreamProvider<DateTime?>((ref) {
  return ref.watch(catalogRepositoryProvider).watchLastSyncAt();
});

/// Estado simples para acompanhar uma sincronização manual disparada pela
/// UI (botão "sincronizar agora").
class SyncNowController extends StateNotifier<AsyncValue<void>> {
  SyncNowController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  Future<void> syncNow() async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(catalogRepositoryProvider).syncNow();
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final syncNowControllerProvider =
    StateNotifierProvider<SyncNowController, AsyncValue<void>>((ref) {
      return SyncNowController(ref);
    });
