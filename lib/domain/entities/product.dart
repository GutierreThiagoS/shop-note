/// Representa um produto do catálogo.
class Product {
  final String id;
  final String categoryId;
  final String sku;
  final String name;
  final String? description;
  final double price;
  final String unit;
  final int stock;
  final String? imageUrl;

  /// Imagens cadastradas manualmente para o produto (fotos da galeria/
  /// câmera ou URLs), na ordem de exibição. A primeira é a capa/miniatura
  /// usada em listas, carrinho e destaques; todas aparecem em slide no
  /// detalhe do produto. Vazio quando o produto não tem foto cadastrada.
  final List<String> images;

  /// Ícone manual escolhido para o produto (chave de `kCatalogIcons`),
  /// usado como aparência quando [images] está vazio. `null` = usar o
  /// ícone automático (calculado a partir do nome).
  final String? iconName;

  /// Índice em `kAvatarColors` correspondente a [iconName]. `null` quando
  /// [iconName] também é `null`.
  final int? iconColorIndex;

  const Product({
    required this.id,
    required this.categoryId,
    required this.sku,
    required this.name,
    this.description,
    required this.price,
    required this.unit,
    required this.stock,
    this.imageUrl,
    this.images = const [],
    this.iconName,
    this.iconColorIndex,
  });

  bool get inStock => stock > 0;

  /// Caminho/URL da imagem de capa, ou `null` se o produto não tem foto.
  String? get coverImage => images.isEmpty ? null : images.first;

  Product copyWith({
    String? id,
    String? categoryId,
    String? sku,
    String? name,
    String? description,
    double? price,
    String? unit,
    int? stock,
    String? imageUrl,
    List<String>? images,
    String? iconName,
    int? iconColorIndex,
  }) {
    return Product(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      imageUrl: imageUrl ?? this.imageUrl,
      images: images ?? this.images,
      iconName: iconName ?? this.iconName,
      iconColorIndex: iconColorIndex ?? this.iconColorIndex,
    );
  }
}
