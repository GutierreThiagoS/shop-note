import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../local/daos/catalog_dao.dart';
import '../local/daos/sync_metadata_dao.dart';
import '../local/database/app_database.dart';
import '../remote/product_catalog_remote_service.dart';

/// Une o serviço remoto de catálogo (mock ou real) com o cache local
/// (Drift). A UI só depende deste repositório: ela nunca fala diretamente
/// com o serviço remoto nem com o banco de dados.
class CatalogRepository {
  CatalogRepository({
    required CatalogDao catalogDao,
    required SyncMetadataDao syncMetadataDao,
    required ProductCatalogRemoteService remoteService,
  }) : _catalogDao = catalogDao,
       _syncMetadataDao = syncMetadataDao,
       _remoteService = remoteService;

  static const _uuid = Uuid();

  final CatalogDao _catalogDao;
  final SyncMetadataDao _syncMetadataDao;
  final ProductCatalogRemoteService _remoteService;

  Stream<List<ProductCategory>> watchCategories() {
    return _catalogDao.watchCategories().map(
      (rows) => rows.map(_categoryFromRow).toList(),
    );
  }

  Stream<List<Product>> watchProducts({String? categoryId, String? search}) {
    return _catalogDao
        .watchProducts(categoryId: categoryId, search: search)
        .asyncMap((rows) async {
          final ids = rows.map((r) => r.id).toList();
          final imagesMap = await _catalogDao.imagesByProductIds(ids);
          return rows
              .map(
                (r) => _productFromRow(r, images: imagesMap[r.id] ?? const []),
              )
              .toList();
        });
  }

  Future<Product?> findProductById(String id) async {
    final row = await _catalogDao.findProductById(id);
    if (row == null) return null;
    final images = await productImages(id);
    return _productFromRow(row, images: images);
  }

  Stream<DateTime?> watchLastSyncAt() {
    return _syncMetadataDao
        .watchValue(SyncMetadataDao.lastSyncKey)
        .map((value) => value == null ? null : DateTime.tryParse(value));
  }

  /// Busca o catálogo completo no serviço remoto (mock hoje, real quando
  /// ligado) e substitui o cache local. Chamado no login, no botão
  /// "sincronizar agora" e pela sincronização em background de 1h em 1h.
  ///
  /// Usa upsert (ver [CatalogDao.replaceCatalog]), então imagens e ícones
  /// cadastrados manualmente em produtos/categorias já existentes não são
  /// perdidos a cada sincronização.
  Future<void> syncNow() async {
    try {
      final snapshot = await _remoteService.fetchCatalog();

      await _catalogDao.replaceCatalog(
        categories: snapshot.categories
            .map(
              (c) => CategoryRowCompanion.insert(
                id: c.id,
                name: c.name,
                imageUrl: Value(c.imageUrl),
                sortOrder: Value(c.sortOrder),
              ),
            )
            .toList(),
        products: snapshot.products
            .map(
              (p) => ProductRowCompanion.insert(
                id: p.id,
                categoryId: p.categoryId,
                sku: p.sku,
                name: p.name,
                description: Value(p.description),
                price: p.price,
                unit: Value(p.unit),
                stock: Value(p.stock),
                imageUrl: Value(p.imageUrl),
              ),
            )
            .toList(),
      );

      await _syncMetadataDao.setValue(
        SyncMetadataDao.lastSyncKey,
        DateTime.now().toIso8601String(),
      );
      await _syncMetadataDao.setValue(
        SyncMetadataDao.lastSyncStatusKey,
        'success',
      );
    } catch (e) {
      await _syncMetadataDao.setValue(
        SyncMetadataDao.lastSyncStatusKey,
        'error: $e',
      );
      rethrow;
    }
  }

  /// Cadastra um produto novo diretamente no banco local (tela "Novo
  /// produto"). Se [categoryId] for informado, o produto é vinculado a essa
  /// categoria existente; caso contrário, [newCategoryName] é usado para
  /// reaproveitar uma categoria já existente com esse nome (comparação sem
  /// diferenciar maiúsculas/minúsculas) ou criar uma categoria nova.
  ///
  /// [images] (opcional) já entra na ordem final desejada — a primeira é a
  /// capa. [iconName]/[iconColorIndex] (opcionais) são usados como
  /// aparência alternativa quando não há imagem.
  ///
  /// Isto é um recurso local (não sincroniza com o serviço remoto); quando
  /// o backend real for ligado, o ideal é expor um endpoint de cadastro e
  /// chamá-lo aqui antes de gravar no banco local.
  Future<Product> createProduct({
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
    final resolvedCategoryId = await _resolveCategoryId(
      categoryId: categoryId,
      newCategoryName: newCategoryName,
    );

    final productId = _uuid.v4();
    await _catalogDao.insertProduct(
      ProductRowCompanion.insert(
        id: productId,
        categoryId: resolvedCategoryId,
        sku: sku,
        name: name,
        description: Value(description),
        price: price,
        unit: Value(unit),
        stock: Value(stock),
        iconName: Value(iconName),
        iconColorIndex: Value(iconColorIndex),
      ),
    );

    if (images.isNotEmpty) {
      await setProductImages(productId, images);
    }

    return Product(
      id: productId,
      categoryId: resolvedCategoryId,
      sku: sku,
      name: name,
      description: description,
      price: price,
      unit: unit,
      stock: stock,
      images: images,
      iconName: iconName,
      iconColorIndex: iconColorIndex,
    );
  }

  /// Atualiza os dados principais (nome, categoria, preço, sku, unidade,
  /// estoque e descrição) de um produto já existente — não muda a
  /// aparência (ver [updateProductAppearance] para ícone/cor e imagens).
  /// Mesma regra de categoria do cadastro: informe [categoryId] para usar
  /// uma categoria já existente, ou [newCategoryName] para reaproveitar
  /// (por nome) ou criar uma categoria nova.
  Future<void> updateProduct({
    required String productId,
    required String name,
    required String sku,
    required double price,
    required String unit,
    required int stock,
    String? description,
    String? categoryId,
    String? newCategoryName,
  }) async {
    final resolvedCategoryId = await _resolveCategoryId(
      categoryId: categoryId,
      newCategoryName: newCategoryName,
    );

    await _catalogDao.updateProductFields(
      productId,
      ProductRowCompanion(
        categoryId: Value(resolvedCategoryId),
        sku: Value(sku),
        name: Value(name),
        description: Value(description),
        price: Value(price),
        unit: Value(unit),
        stock: Value(stock),
      ),
    );
  }

  /// Resolve o id de categoria a usar num cadastro/edição de produto: usa
  /// [categoryId] direto se informado, senão reaproveita uma categoria já
  /// existente com o nome [newCategoryName] (sem diferenciar
  /// maiúsculas/minúsculas) ou cria uma categoria nova com esse nome.
  Future<String> _resolveCategoryId({
    String? categoryId,
    String? newCategoryName,
  }) async {
    assert(
      categoryId != null ||
          (newCategoryName != null && newCategoryName.trim().isNotEmpty),
      'Informe categoryId ou newCategoryName',
    );

    if (categoryId != null) return categoryId;

    final trimmedName = newCategoryName!.trim();
    final existing = await _catalogDao.findCategoryByName(trimmedName);
    if (existing != null) return existing.id;

    final newId = _uuid.v4();
    final allCategories = await _catalogDao.allCategories();
    await _catalogDao.insertCategory(
      CategoryRowCompanion.insert(
        id: newId,
        name: trimmedName,
        sortOrder: Value(allCategories.length),
      ),
    );
    return newId;
  }

  /// Atualiza a aparência (ícone/cor manual e/ou imagens) de um produto já
  /// existente. Passe `images` apenas quando quiser substituir a galeria de
  /// imagens; deixe `null` para não mexer nela.
  Future<void> updateProductAppearance(
    String productId, {
    String? iconName,
    int? iconColorIndex,
    List<String>? images,
  }) async {
    await _catalogDao.updateProductAppearance(
      productId,
      ProductRowCompanion(
        iconName: Value(iconName),
        iconColorIndex: Value(iconColorIndex),
      ),
    );
    if (images != null) {
      await setProductImages(productId, images);
    }
  }

  /// Atualiza a aparência (imagem única e/ou ícone/cor manual) de uma
  /// categoria já existente.
  Future<void> updateCategoryAppearance(
    String categoryId, {
    String? imageUrl,
    String? iconName,
    int? iconColorIndex,
  }) {
    return _catalogDao.updateCategoryAppearance(
      categoryId,
      CategoryRowCompanion(
        imageUrl: Value(imageUrl),
        iconName: Value(iconName),
        iconColorIndex: Value(iconColorIndex),
      ),
    );
  }

  /// Substitui a galeria de imagens de um produto pela lista informada, já
  /// na ordem final desejada (a primeira é a capa).
  Future<void> setProductImages(
    String productId,
    List<String> orderedPaths,
  ) async {
    final companions = [
      for (var i = 0; i < orderedPaths.length; i++)
        ProductImageRowCompanion.insert(
          id: _uuid.v4(),
          productId: productId,
          path: orderedPaths[i],
          sortOrder: Value(i),
        ),
    ];
    await _catalogDao.replaceProductImages(productId, companions);
  }

  Future<List<String>> productImages(String productId) async {
    final rows = await _catalogDao.productImages(productId);
    return rows.map((r) => r.path).toList();
  }

  ProductCategory _categoryFromRow(CategoryRow row) {
    return ProductCategory(
      id: row.id,
      name: row.name,
      imageUrl: row.imageUrl,
      sortOrder: row.sortOrder,
      iconName: row.iconName,
      iconColorIndex: row.iconColorIndex,
    );
  }

  Product _productFromRow(ProductRow row, {List<String> images = const []}) {
    return Product(
      id: row.id,
      categoryId: row.categoryId,
      sku: row.sku,
      name: row.name,
      description: row.description,
      price: row.price,
      unit: row.unit,
      stock: row.stock,
      imageUrl: row.imageUrl,
      images: images,
      iconName: row.iconName,
      iconColorIndex: row.iconColorIndex,
    );
  }
}
