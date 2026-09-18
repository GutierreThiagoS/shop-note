import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_top_bar.dart';
import '../../domain/entities/product.dart';
import '../../providers/providers.dart';
import 'providers/catalog_providers.dart';

const _newCategoryValue = '__new_category__';

/// Tela para editar os dados principais de um produto já existente
/// (nome, categoria, preço, SKU, unidade, estoque e descrição). Para
/// trocar fotos/ícone, use a tela própria "Editar aparência".
class EditProductScreen extends ConsumerStatefulWidget {
  const EditProductScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends ConsumerState<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _priceController = TextEditingController();
  final _unitController = TextEditingController();
  final _stockController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _newCategoryController = TextEditingController();

  bool _initialized = false;
  String? _selectedCategoryId;
  bool _saving = false;

  void _initFrom(Product product) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = product.name;
    _skuController.text = product.sku;
    _priceController.text = product.price
        .toStringAsFixed(2)
        .replaceAll('.', ',');
    _unitController.text = product.unit;
    _stockController.text = '${product.stock}';
    _descriptionController.text = product.description ?? '';
    _selectedCategoryId = product.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    _descriptionController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  Future<void> _save(String productId) async {
    if (!_formKey.currentState!.validate()) return;

    final isNewCategory =
        _selectedCategoryId == null || _selectedCategoryId == _newCategoryValue;

    setState(() => _saving = true);
    try {
      await ref
          .read(catalogRepositoryProvider)
          .updateProduct(
            productId: productId,
            name: _nameController.text.trim(),
            sku: _skuController.text.trim(),
            price: double.parse(_priceController.text.replaceAll(',', '.')),
            unit: _unitController.text.trim().isEmpty
                ? 'UN'
                : _unitController.text.trim(),
            stock: int.tryParse(_stockController.text.trim()) ?? 0,
            description: _descriptionController.text.trim().isEmpty
                ? null
                : _descriptionController.text.trim(),
            categoryId: isNewCategory ? null : _selectedCategoryId,
            newCategoryName: isNewCategory
                ? _newCategoryController.text.trim()
                : null,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Produto atualizado')));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productByIdProvider(widget.productId));
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: const AppTopBar(title: 'Editar produto'),
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return const Center(child: Text('Produto não encontrado.'));
          }
          _initFrom(product);
          final isNewCategory =
              _selectedCategoryId == null ||
              _selectedCategoryId == _newCategoryValue;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do produto *',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Informe o nome do produto'
                      : null,
                ),
                const SizedBox(height: 12),
                categoriesAsync.when(
                  data: (categories) {
                    final hasSelectedCategory = categories.any(
                      (c) => c.id == _selectedCategoryId,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: hasSelectedCategory
                              ? _selectedCategoryId
                              : (_selectedCategoryId == _newCategoryValue
                                    ? _newCategoryValue
                                    : null),
                          decoration: const InputDecoration(
                            labelText: 'Categoria *',
                          ),
                          items: [
                            ...categories.map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            ),
                            const DropdownMenuItem(
                              value: _newCategoryValue,
                              child: Text('+ Nova categoria...'),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _selectedCategoryId = value),
                          validator: (value) =>
                              value == null ? 'Selecione uma categoria' : null,
                        ),
                        if (isNewCategory) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _newCategoryController,
                            decoration: const InputDecoration(
                              labelText: 'Nome da nova categoria *',
                            ),
                            textCapitalization: TextCapitalization.sentences,
                            validator: (value) {
                              if (!isNewCategory) return null;
                              return (value == null || value.trim().isEmpty)
                                  ? 'Informe o nome da categoria'
                                  : null;
                            },
                          ),
                        ],
                      ],
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) =>
                      Text('Erro ao carregar categorias: $error'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: 'Preço (R\$) *',
                          prefixText: 'R\$ ',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Informe o preço';
                          }
                          final parsed = double.tryParse(
                            value.trim().replaceAll(',', '.'),
                          );
                          if (parsed == null || parsed < 0) {
                            return 'Preço inválido';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        decoration: const InputDecoration(
                          labelText: 'Estoque',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: 'Unidade',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _skuController,
                        decoration: const InputDecoration(
                          labelText: 'Código (SKU) *',
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? 'Informe o código'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Descrição'),
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saving ? null : () => _save(product.id),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('Salvar alterações'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erro: $error')),
      ),
    );
  }
}
