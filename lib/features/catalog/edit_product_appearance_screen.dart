import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_top_bar.dart';
import '../../domain/entities/product.dart';
import '../../providers/providers.dart';
import 'providers/catalog_providers.dart';
import 'widgets/icon_color_picker_sheet.dart';
import 'widgets/product_avatar.dart';
import 'widgets/product_images_editor.dart';

/// Tela para editar a aparência (imagens e/ou ícone manual) de um produto
/// que já existe no catálogo — inclusive produtos que vieram da
/// sincronização com o serviço remoto (mock hoje, real no futuro).
class EditProductAppearanceScreen extends ConsumerStatefulWidget {
  const EditProductAppearanceScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<EditProductAppearanceScreen> createState() =>
      _EditProductAppearanceScreenState();
}

class _EditProductAppearanceScreenState
    extends ConsumerState<EditProductAppearanceScreen> {
  bool _initialized = false;
  List<String> _images = [];
  String? _iconName;
  int? _iconColorIndex;
  bool _saving = false;

  void _initFrom(Product product) {
    if (_initialized) return;
    _initialized = true;
    _images = List.of(product.images);
    _iconName = product.iconName;
    _iconColorIndex = product.iconColorIndex;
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

  Future<void> _save(String productId) async {
    setState(() => _saving = true);
    try {
      await ref
          .read(catalogRepositoryProvider)
          .updateProductAppearance(
            productId,
            iconName: _iconName,
            iconColorIndex: _iconColorIndex,
            images: _images,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Aparência atualizada')));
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

    return Scaffold(
      appBar: const AppTopBar(title: 'Aparência do produto'),
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return const Center(child: Text('Produto não encontrado.'));
          }
          _initFrom(product);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ProductImagesEditor(
                images: _images,
                onChanged: (value) => setState(() => _images = value),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Ícone (usado quando não há imagens)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ProductAvatar(
                    name: product.name,
                    size: 56,
                    iconName: _iconName,
                    iconColorIndex: _iconColorIndex,
                  ),
                  const SizedBox(width: 16),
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
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _saving ? null : () => _save(product.id),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Salvar aparência'),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erro: $error')),
      ),
    );
  }
}
