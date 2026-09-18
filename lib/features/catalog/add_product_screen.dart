import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_top_bar.dart';
import 'providers/catalog_providers.dart';
import 'widgets/icon_color_picker_sheet.dart';
import 'widgets/product_avatar.dart';
import 'widgets/product_images_editor.dart';

/// Formulário para cadastrar um novo produto diretamente no banco local.
///
/// Permite escolher uma categoria já existente ou digitar o nome de uma
/// categoria nova na hora (ela é criada automaticamente ao salvar).
class AddProductScreen extends ConsumerStatefulWidget {
  const AddProductScreen({super.key});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

const _newCategoryValue = '__new_category__';

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _priceController = TextEditingController();
  final _unitController = TextEditingController(text: 'UN');
  final _stockController = TextEditingController(text: '0');
  final _descriptionController = TextEditingController();
  final _newCategoryController = TextEditingController();

  String? _selectedCategoryId;
  List<String> _images = [];
  String? _iconName;
  int? _iconColorIndex;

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

  String _autoSku(String name) {
    final base = name
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final suffix = DateTime.now().millisecondsSinceEpoch
        .remainder(10000)
        .toString()
        .padLeft(4, '0');
    return base.isEmpty ? 'PROD-$suffix' : '$base-$suffix';
  }

  Future<void> _pickIcon() async {
    final result = await showIconColorPicker(
      context,
      initialIconName: _iconName,
      initialColorIndex: _iconColorIndex,
    );
    if (result == null) return;
    setState(() {
      _iconName = result.iconName;
      _iconColorIndex = result.colorIndex;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final isNewCategory = _selectedCategoryId == null || _selectedCategoryId == _newCategoryValue;
    final name = _nameController.text.trim();
    final sku = _skuController.text.trim().isEmpty
        ? _autoSku(name)
        : _skuController.text.trim();
    final price = double.parse(_priceController.text.replaceAll(',', '.'));
    final unit = _unitController.text.trim().isEmpty
        ? 'UN'
        : _unitController.text.trim();
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final description = _descriptionController.text.trim();

    final ok = await ref
        .read(addProductControllerProvider.notifier)
        .submit(
          name: name,
          sku: sku,
          price: price,
          unit: unit,
          stock: stock,
          description: description.isEmpty ? null : description,
          categoryId: isNewCategory ? null : _selectedCategoryId,
          newCategoryName: isNewCategory
              ? _newCategoryController.text.trim()
              : null,
          iconName: _iconName,
          iconColorIndex: _iconColorIndex,
          images: _images,
        );

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$name cadastrado no catálogo')));
      Navigator.of(context).pop();
    } else {
      final error = ref.read(addProductControllerProvider).error;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar produto: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final submitting = ref.watch(addProductControllerProvider).isLoading;
    final isNewCategory = _selectedCategoryId == null || _selectedCategoryId == _newCategoryValue;

    return Scaffold(
      appBar: const AppTopBar(title: 'Novo produto'),
      body: Form(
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategoryId,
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
                      validator: (value) {
                        if (value == null) return 'Selecione uma categoria';
                        if (value == _newCategoryValue &&
                            _newCategoryController.text.trim().isEmpty) {
                          return null;
                        }
                        return null;
                      },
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
              error: (error, _) => Text('Erro ao carregar categorias: $error'),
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
                    decoration: const InputDecoration(labelText: 'Estoque'),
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
                    decoration: const InputDecoration(labelText: 'Unidade'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _skuController,
                    decoration: const InputDecoration(
                      labelText: 'Código (SKU)',
                      helperText: 'Deixe em branco para gerar automático',
                    ),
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
            const SizedBox(height: 16),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text(
                  'Aparência (opcional)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Fotos do produto ou um ícone manual, no lugar do ícone '
                  'automático.',
                ),
                childrenPadding: const EdgeInsets.only(bottom: 8),
                children: [
                  ProductImagesEditor(
                    images: _images,
                    onChanged: (value) => setState(() => _images = value),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      ProductAvatar(
                        name: _nameController.text,
                        size: 48,
                        iconName: _iconName,
                        iconColorIndex: _iconColorIndex,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: _pickIcon,
                              child: const Text('Escolher ícone'),
                            ),
                            if (_iconName != null)
                              TextButton(
                                onPressed: () => setState(() {
                                  _iconName = null;
                                  _iconColorIndex = null;
                                }),
                                child: const Text('Usar automático'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: submitting ? null : _submit,
              icon: submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Salvar produto'),
            ),
          ],
        ),
      ),
    );
  }
}
