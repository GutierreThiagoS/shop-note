import 'models/group_dto.dart';
import 'models/product_dto.dart';
import 'models/subgroup_dto.dart';

/// Retrato completo do catálogo (grupos + subgrupos + produtos) obtido do
/// serviço remoto em uma única sincronização.
class CatalogSnapshot {
  final List<GroupDto> groups;
  final List<SubgroupDto> subgroups;
  final List<ProductDto> products;

  CatalogSnapshot({
    required this.groups,
    required this.subgroups,
    required this.products,
  });
}
