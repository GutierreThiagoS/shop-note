import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../catalog_snapshot.dart';
import '../models/category_dto.dart';
import '../models/product_dto.dart';
import '../product_catalog_remote_service.dart';

/// Implementação real do serviço de catálogo, usando [ApiClient]/Dio.
///
/// Este arquivo já está pronto para uso. Para ativá-lo:
/// 1. Ajuste [ApiEndpoints.baseUrl] e os caminhos em `endpoints.dart`;
/// 2. Confirme que o formato de resposta da API bate com [CategoryDto] e
///    [ProductDto] (ajuste os `fromJson` se necessário);
/// 3. Troque `productCatalogRemoteServiceProvider` em
///    `lib/providers/providers.dart` para retornar
///    `HttpProductCatalogRemoteService(apiClient)` em vez do mock.
class HttpProductCatalogRemoteService implements ProductCatalogRemoteService {
  HttpProductCatalogRemoteService(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CatalogSnapshot> fetchCatalog() async {
    final categoriesResponse = await _apiClient.dio.get(
      ApiEndpoints.categories,
    );
    final productsResponse = await _apiClient.dio.get(ApiEndpoints.products);

    final categories = (categoriesResponse.data as List)
        .cast<Map<String, dynamic>>()
        .map(CategoryDto.fromJson)
        .toList();
    final products = (productsResponse.data as List)
        .cast<Map<String, dynamic>>()
        .map(ProductDto.fromJson)
        .toList();

    return CatalogSnapshot(categories: categories, products: products);
  }
}
