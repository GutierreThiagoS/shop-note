import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/product.dart';
import '../../domain/entities/product_group.dart';
import '../../domain/entities/product_subgroup.dart';
import '../../providers/providers.dart';
import 'providers/catalog_providers.dart';
import 'widgets/product_card.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();
  String _search = '';
  String? _selectedGroupId;
  String? _selectedSubgroupId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _goBackOneLevel() {
    setState(() {
      if (_selectedSubgroupId != null) {
        _selectedSubgroupId = null;
      } else if (_selectedGroupId != null) {
        _selectedGroupId = null;
      }
    });
  }

  Future<void> _addToCart(Product product) async {
    await ref.read(cartRepositoryProvider).addToCart(product);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} adicionado ao carrinho')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showingSearch = _search.trim().isNotEmpty;
    final canGoBack =
        !showingSearch && (_selectedGroupId != null || _selectedSubgroupId != null);

    return Scaffold(
      appBar: AppBar(
        leading: canGoBack
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _goBackOneLevel,
              )
            : null,
        title: const Text('Catálogo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar produto por nome ou código...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _search = '');
                        },
                      )
                    : null,
                isDense: true,
              ),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),
          Expanded(
            child: showingSearch
                ? _ProductListView(
                    query: ProductsQuery(search: _search),
                    onAddToCart: _addToCart,
                  )
                : _buildHierarchy(),
          ),
        ],
      ),
    );
  }

  Widget _buildHierarchy() {
    if (_selectedSubgroupId != null) {
      return _ProductListView(
        query: ProductsQuery(subgroupId: _selectedSubgroupId),
        onAddToCart: _addToCart,
      );
    }
    if (_selectedGroupId != null) {
      return _SubgroupListView(
        groupId: _selectedGroupId!,
        onSelected: (subgroup) {
          setState(() => _selectedSubgroupId = subgroup.id);
        },
      );
    }
    return _GroupListView(
      onSelected: (group) {
        setState(() => _selectedGroupId = group.id);
      },
    );
  }
}

class _GroupListView extends ConsumerWidget {
  const _GroupListView({required this.onSelected});

  final void Function(ProductGroup group) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(groupsProvider);

    return groups.when(
      data: (items) {
        if (items.isEmpty) {
          return const _EmptyState(message: 'Nenhum grupo de produtos.');
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final group = items[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(group.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onSelected(group),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          _EmptyState(message: 'Erro ao carregar grupos: $error'),
    );
  }
}

class _SubgroupListView extends ConsumerWidget {
  const _SubgroupListView({required this.groupId, required this.onSelected});

  final String groupId;
  final void Function(ProductSubgroup subgroup) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subgroups = ref.watch(subgroupsProvider(groupId));

    return subgroups.when(
      data: (items) {
        if (items.isEmpty) {
          return const _EmptyState(message: 'Nenhum subgrupo neste grupo.');
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final subgroup = items[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.label_outline),
                title: Text(subgroup.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onSelected(subgroup),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          _EmptyState(message: 'Erro ao carregar subgrupos: $error'),
    );
  }
}

class _ProductListView extends ConsumerWidget {
  const _ProductListView({required this.query, required this.onAddToCart});

  final ProductsQuery query;
  final Future<void> Function(Product product) onAddToCart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider(query));

    return products.when(
      data: (items) {
        if (items.isEmpty) {
          return const _EmptyState(message: 'Nenhum produto encontrado.');
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final product = items[index];
            return ProductCard(
              product: product,
              onTap: () => context.push('/catalog/product/${product.id}'),
              onAddToCart: () => onAddToCart(product),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          _EmptyState(message: 'Erro ao carregar produtos: $error'),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
    );
  }
}
