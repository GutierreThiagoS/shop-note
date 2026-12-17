import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../providers/providers.dart';
import 'providers/catalog_providers.dart';
import 'widgets/category_appearance_sheet.dart';
import 'widgets/product_avatar.dart';
import 'widgets/product_card.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();
  String _search = '';
  String? _selectedCategoryId;
  String? _selectedCategoryName;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addToCart(Product product) async {
    await ref.read(cartRepositoryProvider).addToCart(product);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} adicionado ao carrinho')),
    );
  }

  /// Usado tanto pela seta de voltar da topbar quanto pelo botão físico/
  /// gesto de voltar do aparelho: primeiro limpa a busca, depois sai da
  /// categoria selecionada e só then (na raiz do Catálogo) pergunta se o
  /// usuário quer sair do app.
  Future<void> _handleBackPressed() async {
    if (_search.trim().isNotEmpty) {
      _searchController.clear();
      setState(() => _search = '');
      return;
    }
    if (_selectedCategoryId != null) {
      setState(() {
        _selectedCategoryId = null;
        _selectedCategoryName = null;
      });
      return;
    }
    await confirmAndExitApp(context);
  }

  @override
  Widget build(BuildContext context) {
    final showingSearch = _search.trim().isNotEmpty;
    final canGoBack = !showingSearch && _selectedCategoryId != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleBackPressed();
      },
      child: Scaffold(
        appBar: AppTopBar(
          title: !showingSearch && _selectedCategoryName != null
              ? _selectedCategoryName!
              : 'Catálogo',
          leading: canGoBack
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _handleBackPressed,
                )
              : null,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/catalog/add'),
          icon: const Icon(Icons.add),
          label: const Text('Novo produto'),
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
      ),
    );
  }

  Widget _buildHierarchy() {
    if (_selectedCategoryId != null) {
      return _ProductListView(
        query: ProductsQuery(categoryId: _selectedCategoryId),
        onAddToCart: _addToCart,
      );
    }
    return _CategoryListView(
      onSelected: (category) {
        setState(() {
          _selectedCategoryId = category.id;
          _selectedCategoryName = category.name;
        });
      },
    );
  }
}

class _CategoryListView extends ConsumerWidget {
  const _CategoryListView({required this.onSelected});

  final void Function(ProductCategory category) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);

    return categories.when(
      data: (items) {
        if (items.isEmpty) {
          return const _EmptyState(message: 'Nenhuma categoria de produtos.');
        }
        return GridView.builder(
          // Espaço embaixo para o botão "Novo produto" não cobrir os cards.
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.5,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final category = items[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  InkWell(
                    onTap: () => onSelected(category),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ProductAvatar(
                            name: category.name,
                            size: 40,
                            imagePath: category.imageUrl,
                            iconName: category.iconName,
                            iconColorIndex: category.iconColorIndex,
                          ),
                          Text(
                            category.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 2,
                    top: 2,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Editar aparência',
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: context.appColors.muted,
                      ),
                      onPressed: () =>
                          showCategoryAppearanceSheet(context, ref, category),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          _EmptyState(message: 'Erro ao carregar categorias: $error'),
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
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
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
          style: TextStyle(color: context.appColors.muted),
        ),
      ),
    );
  }
}
