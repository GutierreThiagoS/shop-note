/// Representa uma categoria de produtos (antes chamada de "grupo").
class ProductCategory {
  final String id;
  final String name;

  /// Imagem única cadastrada manualmente (foto da galeria/câmera ou URL).
  /// `null` quando a categoria usa o ícone automático ou um ícone manual.
  final String? imageUrl;

  final int sortOrder;

  /// Ícone manual escolhido para a categoria (chave de `kCatalogIcons`),
  /// usado como aparência quando [imageUrl] é `null`.
  final String? iconName;

  /// Índice em `kAvatarColors` correspondente a [iconName].
  final int? iconColorIndex;

  const ProductCategory({
    required this.id,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
    this.iconName,
    this.iconColorIndex,
  });

  ProductCategory copyWith({
    String? id,
    String? name,
    String? imageUrl,
    int? sortOrder,
    String? iconName,
    int? iconColorIndex,
  }) {
    return ProductCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: imageUrl ?? this.imageUrl,
      sortOrder: sortOrder ?? this.sortOrder,
      iconName: iconName ?? this.iconName,
      iconColorIndex: iconColorIndex ?? this.iconColorIndex,
    );
  }
}
