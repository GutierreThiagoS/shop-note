import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/daos/cart_dao.dart';
import '../data/local/daos/catalog_dao.dart';
import '../data/local/daos/orders_dao.dart';
import '../data/local/daos/reminders_dao.dart';
import '../data/local/daos/shopping_lists_dao.dart';
import '../data/local/daos/sync_metadata_dao.dart';
import '../data/local/database/app_database.dart';
import '../data/remote/auth_remote_service.dart';
import '../data/remote/mock/mock_auth_remote_service.dart';
import '../data/remote/mock/mock_product_catalog_remote_service.dart';
import '../data/remote/product_catalog_remote_service.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/cart_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/orders_repository.dart';
import '../data/repositories/reminders_repository.dart';
import '../data/repositories/shopping_lists_repository.dart';
import '../services/backup/backup_service.dart';
import '../services/notifications/notification_service.dart';

// ---------------------------------------------------------------------------
// Infraestrutura (banco local, DAOs)
// ---------------------------------------------------------------------------

/// Instância única do banco de dados local (Drift) para todo o app.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final catalogDaoProvider = Provider<CatalogDao>((ref) {
  return ref.watch(appDatabaseProvider).catalogDao;
});

final cartDaoProvider = Provider<CartDao>((ref) {
  return ref.watch(appDatabaseProvider).cartDao;
});

final remindersDaoProvider = Provider<RemindersDao>((ref) {
  return ref.watch(appDatabaseProvider).remindersDao;
});

final ordersDaoProvider = Provider<OrdersDao>((ref) {
  return ref.watch(appDatabaseProvider).ordersDao;
});

final shoppingListsDaoProvider = Provider<ShoppingListsDao>((ref) {
  return ref.watch(appDatabaseProvider).shoppingListsDao;
});

final syncMetadataDaoProvider = Provider<SyncMetadataDao>((ref) {
  return ref.watch(appDatabaseProvider).syncMetadataDao;
});

// ---------------------------------------------------------------------------
// Serviços remotos — MOCK por padrão.
//
// Para ligar o backend real, troque os dois providers abaixo para as
// implementações em `lib/data/remote/real/` (basta descomentar/ajustar,
// nenhuma outra camada do app precisa ser alterada):
//
//   final apiClient = ApiClient();
//   final productCatalogRemoteServiceProvider =
//       Provider<ProductCatalogRemoteService>((ref) {
//     return HttpProductCatalogRemoteService(apiClient);
//   });
// ---------------------------------------------------------------------------

final productCatalogRemoteServiceProvider =
    Provider<ProductCatalogRemoteService>((ref) {
      return MockProductCatalogRemoteService();
    });

final authRemoteServiceProvider = Provider<AuthRemoteService>((ref) {
  return MockAuthRemoteService();
});

// ---------------------------------------------------------------------------
// Serviços de plataforma
// ---------------------------------------------------------------------------

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

// ---------------------------------------------------------------------------
// Repositórios — camada usada pela UI
// ---------------------------------------------------------------------------

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(
    catalogDao: ref.watch(catalogDaoProvider),
    syncMetadataDao: ref.watch(syncMetadataDaoProvider),
    remoteService: ref.watch(productCatalogRemoteServiceProvider),
  );
});

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  return CartRepository(
    cartDao: ref.watch(cartDaoProvider),
    catalogDao: ref.watch(catalogDaoProvider),
  );
});

final remindersRepositoryProvider = Provider<RemindersRepository>((ref) {
  return RemindersRepository(
    remindersDao: ref.watch(remindersDaoProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
});

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(ordersDao: ref.watch(ordersDaoProvider));
});

final shoppingListsRepositoryProvider = Provider<ShoppingListsRepository>((
  ref,
) {
  return ShoppingListsRepository(
    dao: ref.watch(shoppingListsDaoProvider),
    catalogRepository: ref.watch(catalogRepositoryProvider),
    cartRepository: ref.watch(cartRepositoryProvider),
  );
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(appDatabaseProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    authRemoteService: ref.watch(authRemoteServiceProvider),
  );
});
