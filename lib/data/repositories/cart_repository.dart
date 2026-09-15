import '../../domain/entities/cart_item.dart';
import '../../domain/entities/product.dart';
import '../local/daos/cart_dao.dart';

/// Repositório do carrinho de compras, persistido localmente no Drift.
class CartRepository {
  CartRepository({required CartDao cartDao}) : _cartDao = cartDao;

  final CartDao _cartDao;

  Stream<List<CartItem>> watchCart() {
    return _cartDao.watchCart().map(
      (rows) => rows.map(_cartItemFromRow).toList(),
    );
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

  CartItem _cartItemFromRow(CartRow row) {
    return CartItem(
      product: Product(
        id: row.product.id,
        groupId: row.product.groupId,
        subgroupId: row.product.subgroupId,
        sku: row.product.sku,
        name: row.product.name,
        description: row.product.description,
        price: row.product.price,
        unit: row.product.unit,
        stock: row.product.stock,
        imageUrl: row.product.imageUrl,
      ),
      quantity: row.quantity,
    );
  }
}
