import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/product_category.dart';
import '../../../providers/providers.dart';
import 'icon_color_picker_sheet.dart';
import 'image_source_sheet.dart';
import 'product_avatar.dart';

/// Abre a edição de aparência de uma categoria: uma única imagem (câmera,
/// galeria ou URL) ou um ícone + cor manual. Salva direto no banco local.
Future<void> showCategoryAppearanceSheet(
  BuildContext context,
  WidgetRef ref,
  ProductCategory category,
) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (context) => _CategoryAppearanceSheet(category: category, ref: ref),
  );
}

class _CategoryAppearanceSheet extends StatefulWidget {
  const _CategoryAppearanceSheet({required this.category, required this.ref});

  final ProductCategory category;
  final WidgetRef ref;

  @override
  State<_CategoryAppearanceSheet> createState() =>
      _CategoryAppearanceSheetState();
}

class _CategoryAppearanceSheetState extends State<_CategoryAppearanceSheet> {
  String? _imagePath;
  String? _iconName;
  int? _iconColorIndex;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _imagePath = widget.category.imageUrl;
    _iconName = widget.category.iconName;
    _iconColorIndex = widget.category.iconColorIndex;
  }

  Future<void> _pickImage() async {
    final path = await pickCatalogImage(context);
    if (path == null) return;
    setState(() {
      _imagePath = path;
      // Uma categoria mostra imagem OU ícone — escolher uma foto limpa o
      // ícone manual, já que a foto sempre tem prioridade na exibição.
    });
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
      _imagePath = null;
    });
  }

  void _resetToAutomatic() {
    setState(() {
      _imagePath = null;
      _iconName = null;
      _iconColorIndex = null;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.ref
          .read(catalogRepositoryProvider)
          .updateCategoryAppearance(
            widget.category.id,
            imageUrl: _imagePath,
            iconName: _iconName,
            iconColorIndex: _iconColorIndex,
          );
      if (!mounted) return;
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
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Aparência de ${widget.category.name}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: ProductAvatar(
                name: widget.category.name,
                size: 84,
                imagePath: _imagePath,
                iconName: _iconName,
                iconColorIndex: _iconColorIndex,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Escolher imagem'),
                ),
                OutlinedButton.icon(
                  onPressed: _pickIcon,
                  icon: const Icon(Icons.emoji_symbols_outlined),
                  label: const Text('Escolher ícone'),
                ),
                if (_imagePath != null || _iconName != null)
                  TextButton(
                    onPressed: _resetToAutomatic,
                    child: const Text('Usar automático'),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
