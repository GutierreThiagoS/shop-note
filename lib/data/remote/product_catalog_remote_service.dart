import 'catalog_snapshot.dart';

/// Contrato do serviço remoto de catálogo (produtos, grupos e subgrupos).
///
/// Hoje o app usa `MockProductCatalogRemoteService`, que devolve dados
/// mockados. Quando o backend real estiver disponível, basta trocar o
/// provider (ver lib/providers/providers.dart) para
/// `HttpProductCatalogRemoteService` — nenhuma outra camada do app precisa
/// mudar, pois todas dependem apenas desta interface.
abstract class ProductCatalogRemoteService {
  Future<CatalogSnapshot> fetchCatalog();
}
