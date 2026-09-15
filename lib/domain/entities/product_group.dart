/// Representa um grupo de produtos (categoria de nível 1).
class ProductGroup {
  final String id;
  final String name;
  final String? imageUrl;
  final int sortOrder;

  const ProductGroup({
    required this.id,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
  });

  ProductGroup copyWith({
    String? id,
    String? name,
    String? imageUrl,
    int? sortOrder,
  }) {
    return ProductGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
