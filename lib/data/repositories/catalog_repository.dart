import 'package:drift/drift.dart' show Value;

import '../../domain/entities/product.dart';
import '../../domain/entities/product_group.dart';
import '../../domain/entities/product_subgroup.dart';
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

  final CatalogDao _catalogDao;
  final SyncMetadataDao _syncMetadataDao;
  final ProductCatalogRemoteService _remoteService;

  Stream<List<ProductGroup>> watchGroups() {
    return _catalogDao.watchGroups().map(
      (rows) => rows.map(_groupFromRow).toList(),
    );
  }

  Stream<List<ProductSubgroup>> watchSubgroups(String groupId) {
    return _catalogDao
        .watchSubgroups(groupId)
        .map((rows) => rows.map(_subgroupFromRow).toList());
  }

  Stream<List<Product>> watchProducts({
    String? groupId,
    String? subgroupId,
    String? search,
  }) {
    return _catalogDao
        .watchProducts(groupId: groupId, subgroupId: subgroupId, search: search)
        .map((rows) => rows.map(_productFromRow).toList());
  }

  Future<Product?> findProductById(String id) async {
    final row = await _catalogDao.findProductById(id);
    return row == null ? null : _productFromRow(row);
  }

  Stream<DateTime?> watchLastSyncAt() {
    return _syncMetadataDao
        .watchValue(SyncMetadataDao.lastSyncKey)
        .map((value) => value == null ? null : DateTime.tryParse(value));
  }

  /// Busca o catálogo completo no serviço remoto (mock hoje, real quando
  /// ligado) e substitui o cache local. Chamado no login, no botão
  /// "sincronizar agora" e pela sincronização em background de 1h em 1h.
  Future<void> syncNow() async {
    try {
      final snapshot = await _remoteService.fetchCatalog();

      await _catalogDao.replaceCatalog(
        groups: snapshot.groups
            .map(
              (g) => GroupRowCompanion.insert(
                id: g.id,
                name: g.name,
                imageUrl: Value(g.imageUrl),
                sortOrder: Value(g.sortOrder),
              ),
            )
            .toList(),
        subgroups: snapshot.subgroups
            .map(
              (s) => SubgroupRowCompanion.insert(
                id: s.id,
                groupId: s.groupId,
                name: s.name,
                imageUrl: Value(s.imageUrl),
                sortOrder: Value(s.sortOrder),
              ),
            )
            .toList(),
        products: snapshot.products
            .map(
              (p) => ProductRowCompanion.insert(
                id: p.id,
                groupId: p.groupId,
                subgroupId: p.subgroupId,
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

  ProductGroup _groupFromRow(GroupRow row) {
    return ProductGroup(
      id: row.id,
      name: row.name,
      imageUrl: row.imageUrl,
      sortOrder: row.sortOrder,
    );
  }

  ProductSubgroup _subgroupFromRow(SubgroupRow row) {
    return ProductSubgroup(
      id: row.id,
      groupId: row.groupId,
      name: row.name,
      imageUrl: row.imageUrl,
      sortOrder: row.sortOrder,
    );
  }

  Product _productFromRow(ProductRow row) {
    return Product(
      id: row.id,
      groupId: row.groupId,
      subgroupId: row.subgroupId,
      sku: row.sku,
      name: row.name,
      description: row.description,
      price: row.price,
      unit: row.unit,
      stock: row.stock,
      imageUrl: row.imageUrl,
    );
  }
}
