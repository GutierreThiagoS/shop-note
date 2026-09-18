/// Um item dentro de um pedido já finalizado — guarda uma "foto" dos
/// dados do produto no momento da compra (nome, código, preço, imagem e
/// ícone), já que o produto em si pode ter sido editado ou removido do
/// catálogo depois.
class OrderItem {
  final String productId;
  final String productName;
  final String productSku;
  final double unitPrice;
  final int quantity;
  final String? imagePath;
  final String? iconName;
  final int? iconColorIndex;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.productSku,
    required this.unitPrice,
    required this.quantity,
    this.imagePath,
    this.iconName,
    this.iconColorIndex,
  });

  double get subtotal => unitPrice * quantity;
}
