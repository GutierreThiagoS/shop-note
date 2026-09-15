import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../catalog_snapshot.dart';
import '../models/group_dto.dart';
import '../models/product_dto.dart';
import '../models/subgroup_dto.dart';
import '../product_catalog_remote_service.dart';

/// Implementação mockada do serviço de catálogo: lê os arquivos JSON em
/// `assets/mock/` (como se fossem a resposta de uma API real) e simula uma
/// pequena latência de rede.
///
/// Isto é o que está ativo por padrão hoje. Quando o backend estiver
/// disponível, troque o provider `productCatalogRemoteServiceProvider` em
/// `lib/providers/providers.dart` para usar `HttpProductCatalogRemoteService`.
class MockProductCatalogRemoteService implements ProductCatalogRemoteService {
  @override
  Future<CatalogSnapshot> fetchCatalog() async {
    await Future.delayed(const Duration(milliseconds: 600));

    final groupsJson = await _loadJsonList('assets/mock/groups.json');
    final subgroupsJson = await _loadJsonList('assets/mock/subgroups.json');
    final productsJson = await _loadJsonList('assets/mock/products.json');

    return CatalogSnapshot(
      groups: groupsJson.map(GroupDto.fromJson).toList(),
      subgroups: subgroupsJson.map(SubgroupDto.fromJson).toList(),
      products: productsJson.map(ProductDto.fromJson).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> _loadJsonList(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }
}
