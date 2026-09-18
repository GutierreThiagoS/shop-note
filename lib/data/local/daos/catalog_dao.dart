import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/categories_table.dart';
import '../database/tables/product_images_table.dart';
import '../database/tables/products_table.dart';

part 'catalog_dao.g.dart';

/// Acesso a categorias, produtos e imagens de produto no banco local.
@DriftAccessor(
  tables: [CategoriesTable, ProductsTable, ProductImagesTable],
)
class CatalogDao extends DatabaseAccessor<AppDatabase> with _$CatalogDaoMixin {
  CatalogDao(super.db);

  Stream<List<CategoryRow>> watchCategories() {
    return (select(categoriesTable)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Future<List<CategoryRow>> allCategories() {
    return (select(categoriesTable)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  Future<CategoryRow?> findCategoryByName(String name) {
    return (select(categoriesTable)..where(
          (t) => t.name.lower().equals(name.trim().toLowerCase()),
        ))
        .getSingleOrNull();
  }

  Stream<List<ProductRow>> watchProducts({String? categoryId, String? search}) {
    final query = select(productsTable);
    if (categoryId != null) {
      query.where((t) => t.categoryId.equals(categoryId));
    }
    if (search != null && search.trim().isNotEmpty) {
      final term = '%${search.trim()}%';
      query.where((t) => t.name.like(term) | t.sku.like(term));
    }
    query.orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch();
  }

  Future<ProductRow?> findProductById(String id) {
    return (select(productsTable)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Todas as imagens de um produto, na ordem em que devem ser exibidas
  /// (a primeira é a capa).
  Future<List<ProductImageRow>> productImages(String productId) {
    return (select(productImagesTable)
          ..where((t) => t.productId.equals(productId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  /// Imagens de vários produtos de uma vez (usado ao montar a lista do
  /// catálogo), agrupadas por `productId`.
  Future<Map<String, List<String>>> imagesByProductIds(
    List<String> productIds,
  ) async {
    if (productIds.isEmpty) return {};
    final rows =
        await (select(productImagesTable)
              ..where((t) => t.productId.isIn(productIds))
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    final result = <String, List<String>>{};
    for (final row in rows) {
      result.putIfAbsent(row.productId, () => []).add(row.path);
    }
    return result;
  }

  Stream<List<ProductImageRow>> watchProductImages(String productId) {
    return (select(productImagesTable)
          ..where((t) => t.productId.equals(productId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  /// Substitui todo o catálogo local pelo conjunto recebido do serviço
  /// remoto (mock ou real). Usa "upsert" (insere ou atualiza só as colunas
  /// enviadas) em vez de apagar tudo, para não perder as imagens/ícones que
  /// o usuário cadastrou manualmente em produtos e categorias já
  /// existentes a cada sincronização de 1h em 1h. Categorias e produtos que
  /// não vieram mais do serviço remoto são removidos.
  Future<void> replaceCatalog({
    required List<CategoryRowCompanion> categories,
    required List<ProductRowCompanion> products,
  }) async {
    await db.transaction(() async {
      final incomingCategoryIds = categories.map((c) => c.id.value).toSet();
      final incomingProductIds = products.map((p) => p.id.value).toSet();

      final existingCategoryIds = await select(
        categoriesTable,
      ).map((r) => r.id).get();
      final existingProductIds = await select(
        productsTable,
      ).map((r) => r.id).get();

      final categoryIdsToRemove = existingCategoryIds
          .where((id) => !incomingCategoryIds.contains(id))
          .toList();
      final productIdsToRemove = existingProductIds
          .where((id) => !incomingProductIds.contains(id))
          .toList();

      if (productIdsToRemove.isNotEmpty) {
        await (delete(
          productsTable,
        )..where((t) => t.id.isIn(productIdsToRemove))).go();
      }
      if (categoryIdsToRemove.isNotEmpty) {
        await (delete(
          categoriesTable,
        )..where((t) => t.id.isIn(categoryIdsToRemove))).go();
      }

      await batch((b) {
        b.insertAllOnConflictUpdate(categoriesTable, categories);
        b.insertAllOnConflictUpdate(productsTable, products);
      });
    });
  }

  /// Insere uma categoria nova (usado ao cadastrar produto com categoria
  /// digitada na hora, fora da sincronização com o serviço remoto).
  Future<void> insertCategory(CategoryRowCompanion category) {
    return into(categoriesTable).insert(category);
  }

  /// Atualiza só a aparência (ícone/cor ou imagem) de uma categoria.
  Future<void> updateCategoryAppearance(
    String categoryId,
    CategoryRowCompanion patch,
  ) {
    return (update(
      categoriesTable,
    )..where((t) => t.id.equals(categoryId))).write(patch);
  }

  /// Insere um único produto novo (usado pela tela de cadastro de produto),
  /// sem afetar o restante do catálogo já sincronizado.
  Future<void> insertProduct(ProductRowCompanion product) {
    return into(productsTable).insert(product);
  }

  /// Atualiza só a aparência (ícone/cor) de um produto já existente.
  Future<void> updateProductAppearance(
    String productId,
    ProductRowCompanion patch,
  ) {
    return (update(
      productsTable,
    )..where((t) => t.id.equals(productId))).write(patch);
  }

  /// Atualiza os dados principais (nome, categoria, preço, sku, unidade,
  /// estoque, descrição) de um produto já existente. Não toca em
  /// ícone/cor nem nas imagens — para isso, ver [updateProductAppearance] e
  /// [replaceProductImages].
  Future<void> updateProductFields(
    String productId,
    ProductRowCompanion patch,
  ) {
    return (update(
      productsTable,
    )..where((t) => t.id.equals(productId))).write(patch);
  }

  /// Substitui as imagens de um produto pela lista informada (já na ordem
  /// final desejada), de forma transacional.
  Future<void> replaceProductImages(
    String productId,
    List<ProductImageRowCompanion> images,
  ) async {
    await db.transaction(() async {
      await (delete(
        productImagesTable,
      )..where((t) => t.productId.equals(productId))).go();
      if (images.isNotEmpty) {
        await batch((b) => b.insertAll(productImagesTable, images));
      }
    });
  }
}
