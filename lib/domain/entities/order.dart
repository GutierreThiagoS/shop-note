/// Um pedido já finalizado a partir do carrinho ("carrinho fechado").
/// [itemCount] é a soma das quantidades dos itens do pedido.
class Order {
  final String id;
  final DateTime createdAt;
  final double total;
  final int itemCount;

  const Order({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.itemCount,
  });
}
