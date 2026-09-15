import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables/groups_table.dart';
import '../database/tables/products_table.dart';
import '../database/tables/subgroups_table.dart';

part 'catalog_dao.g.dart';

/// Acesso a grupos, subgrupos e produtos no banco local.
@DriftAccessor(tables: [GroupsTable, SubgroupsTable, ProductsTable])
class CatalogDao extends DatabaseAccessor<AppDatabase> with _$CatalogDaoMixin {
  CatalogDao(super.db);

  Stream<List<GroupRow>> watchGroups() {
    return (select(groupsTable)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Stream<List<SubgroupRow>> watchSubgroups(String groupId) {
    return (select(subgroupsTable)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Stream<List<ProductRow>> watchProducts({
    String? groupId,
    String? subgroupId,
    String? search,
  }) {
    final query = select(productsTable);
    if (subgroupId != null) {
      query.where((t) => t.subgroupId.equals(subgroupId));
    } else if (groupId != null) {
      query.where((t) => t.groupId.equals(groupId));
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

  /// Substitui todo o catálogo local pelo conjunto recebido do serviço
  /// remoto (mock ou real), de forma transacional.
  Future<void> replaceCatalog({
    required List<GroupRowCompanion> groups,
    required List<SubgroupRowCompanion> subgroups,
    required List<ProductRowCompanion> products,
  }) async {
    await db.transaction(() async {
      await delete(productsTable).go();
      await delete(subgroupsTable).go();
      await delete(groupsTable).go();

      await batch((b) {
        b.insertAll(groupsTable, groups);
        b.insertAll(subgroupsTable, subgroups);
        b.insertAll(productsTable, products);
      });
    });
  }
}
