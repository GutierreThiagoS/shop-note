/// Representa um produto do catálogo.
class Product {
  final String id;
  final String groupId;
  final String subgroupId;
  final String sku;
  final String name;
  final String? description;
  final double price;
  final String unit;
  final int stock;
  final String? imageUrl;

  const Product({
    required this.id,
    required this.groupId,
    required this.subgroupId,
    required this.sku,
    required this.name,
    this.description,
    required this.price,
    required this.unit,
    required this.stock,
    this.imageUrl,
  });

  bool get inStock => stock > 0;

  Product copyWith({
    String? id,
    String? groupId,
    String? subgroupId,
    String? sku,
    String? name,
    String? description,
    double? price,
    String? unit,
    int? stock,
    String? imageUrl,
  }) {
    return Product(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      subgroupId: subgroupId ?? this.subgroupId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
