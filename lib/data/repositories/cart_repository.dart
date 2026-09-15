import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';
import '../local/daos/cart_dao.dart';
import '../local/daos/catalog_dao.dart';

/// Repositório do carrinho de compras, persistido localmente no Drift.
class CartRepository {
  CartRepository({required CartDao cartDao, required CatalogDao catalogDao})
    : _cartDao = cartDao,
      _catalogDao = catalogDao;

  final CartDao _cartDao;
  final CatalogDao _catalogDao;

  Stream<List<CartItem>> watchCart() {
    return _cartDao.watchCart().asyncMap((rows) async {
      final productIds = rows.map((r) => r.product.id).toList();
      final imagesMap = await _catalogDao.imagesByProductIds(productIds);
      return rows
          .map(
            (row) =>
                _cartItemFromRow(row, imagesMap[row.product.id] ?? const []),
          )
          .toList();
    });
  }

  Future<void> addToCart(Product product, {int quantity = 1}) async {
    final current = await _cartDao.quantityOf(product.id);
    await _cartDao.upsertItem(product.id, current + quantity);
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    if (quantity <= 0) {
      await _cartDao.removeItem(productId);
    } else {
      await _cartDao.upsertItem(productId, quantity);
    }
  }

  Future<void> removeItem(String productId) => _cartDao.removeItem(productId);

  Future<void> clear() => _cartDao.clear();

  CartItem _cartItemFromRow(CartRow row, List<String> images) {
    return CartItem(
      product: Product(
        id: row.product.id,
        categoryId: row.product.categoryId,
        sku: row.product.sku,
        name: row.product.name,
        description: row.product.description,
        price: row.product.price,
        unit: row.product.unit,
        stock: row.product.stock,
        imageUrl: row.product.imageUrl,
        images: images,
        iconName: row.product.iconName,
        iconColorIndex: row.product.iconColorIndex,
      ),
      quantity: row.quantity,
    );
  }
}
