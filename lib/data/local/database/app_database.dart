import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../daos/cart_dao.dart';
import '../daos/catalog_dao.dart';
import '../daos/orders_dao.dart';
import '../daos/reminders_dao.dart';
import '../daos/sync_metadata_dao.dart';
import 'tables/cart_items_table.dart';
import 'tables/categories_table.dart';
import 'tables/order_items_table.dart';
import 'tables/orders_table.dart';
import 'tables/product_images_table.dart';
import 'tables/products_table.dart';
import 'tables/reminders_table.dart';
import 'tables/sync_metadata_table.dart';

part 'app_database.g.dart';

/// Banco de dados local (SQLite via Drift) usado como fonte única de
/// verdade para a UI. Todo dado que chega do serviço remoto (mock hoje,
/// real no futuro) é gravado aqui, e a UI sempre lê a partir do banco.
@DriftDatabase(
  tables: [
    CategoriesTable,
    ProductsTable,
    ProductImagesTable,
    CartItemsTable,
    RemindersTable,
    SyncMetadataTable,
    OrdersTable,
    OrderItemsTable,
  ],
  daos: [CatalogDao, CartDao, RemindersDao, SyncMetadataDao, OrdersDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 -> v2: adiciona a tabela de múltiplas imagens de produto e as
      // colunas de ícone/cor manuais em produtos e categorias (recurso de
      // "aparência" do catálogo). Não apaga nada do que já existia.
      if (from < 2) {
        await m.createTable(productImagesTable);
        await m.addColumn(productsTable, productsTable.iconName);
        await m.addColumn(productsTable, productsTable.iconColorIndex);
        await m.addColumn(categoriesTable, categoriesTable.iconName);
        await m.addColumn(categoriesTable, categoriesTable.iconColorIndex);
      }
      // v2 -> v3: histórico de pedidos finalizados ("carrinhos fechados").
      if (from < 3) {
        await m.createTable(ordersTable);
        await m.createTable(orderItemsTable);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'app_b2b_teste.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
