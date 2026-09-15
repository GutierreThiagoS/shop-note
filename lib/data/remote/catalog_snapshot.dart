import 'models/category_dto.dart';
import 'models/product_dto.dart';

/// Retrato completo do catálogo (categorias + produtos) obtido do serviço
/// remoto em uma única sincronização.
class CatalogSnapshot {
  final List<CategoryDto> categories;
  final List<ProductDto> products;

  CatalogSnapshot({required this.categories, required this.products});
}
