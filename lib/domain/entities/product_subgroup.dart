/// Representa um subgrupo de produtos (categoria de nível 2, filho de um grupo).
class ProductSubgroup {
  final String id;
  final String groupId;
  final String name;
  final String? imageUrl;
  final int sortOrder;

  const ProductSubgroup({
    required this.id,
    required this.groupId,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
  });

  ProductSubgroup copyWith({
    String? id,
    String? groupId,
    String? name,
    String? imageUrl,
    int? sortOrder,
  }) {
    return ProductSubgroup(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
