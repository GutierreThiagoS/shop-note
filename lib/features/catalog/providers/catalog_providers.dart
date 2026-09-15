import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/product.dart';
import '../../../domain/entities/product_category.dart';
import '../../../providers/providers.dart';

final categoriesProvider = StreamProvider<List<ProductCategory>>((ref) {
  return ref.watch(catalogRepositoryProvider).watchCategories();
});

class ProductsQuery {
  final String? categoryId;
  final String? search;

  const ProductsQuery({this.categoryId, this.search});

  @override
  bool operator ==(Object other) {
    return other is ProductsQuery &&
        other.categoryId == categoryId &&
        other.search == search;
  }

  @override
  int get hashCode => Object.hash(categoryId, search);
}

final productsProvider =
    StreamProvider.autoDispose.family<List<Product>, ProductsQuery>((
      ref,
      query,
    ) {
      return ref
          .watch(catalogRepositoryProvider)
          .watchProducts(categoryId: query.categoryId, search: query.search);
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

/// Controla o envio do formulário de cadastro de produto novo.
class AddProductController extends StateNotifier<AsyncValue<void>> {
  AddProductController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  Future<bool> submit({
    required String name,
    required String sku,
    required double price,
    required String unit,
    required int stock,
    String? description,
    String? categoryId,
    String? newCategoryName,
    String? iconName,
    int? iconColorIndex,
    List<String> images = const [],
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref
          .read(catalogRepositoryProvider)
          .createProduct(
            name: name,
            sku: sku,
            price: price,
            unit: unit,
            stock: stock,
            description: description,
            categoryId: categoryId,
            newCategoryName: newCategoryName,
            iconName: iconName,
            iconColorIndex: iconColorIndex,
            images: images,
          );
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final addProductControllerProvider =
    StateNotifierProvider.autoDispose<AddProductController, AsyncValue<void>>(
      (ref) => AddProductController(ref),
    );
