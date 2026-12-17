import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'catalog_image.dart';
import 'image_source_sheet.dart';

/// Editor de galeria de imagens de um produto: adicionar (câmera, galeria
/// ou URL), remover e reordenar por arrastar. A primeira imagem da lista é
/// sempre a capa/miniatura do produto.
class ProductImagesEditor extends StatelessWidget {
  const ProductImagesEditor({
    super.key,
    required this.images,
    required this.onChanged,
    this.maxImages = 8,
  });

  final List<String> images;
  final ValueChanged<List<String>> onChanged;
  final int maxImages;

  Future<void> _addImage(BuildContext context) async {
    if (images.length >= maxImages) return;
    final path = await pickCatalogImage(context);
    if (path == null) return;
    onChanged([...images, path]);
  }

  void _removeAt(int index) {
    final updated = [...images]..removeAt(index);
    onChanged(updated);
  }

  void _reorder(int oldIndex, int newIndex) {
    final updated = [...images];
    if (newIndex > oldIndex) newIndex -= 1;
    final item = updated.removeAt(oldIndex);
    updated.insert(newIndex, item);
    onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final atLimit = images.length >= maxImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Imagens do produto',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(width: 6),
            Text(
              '(${images.length}/$maxImages)',
              style: TextStyle(color: context.appColors.muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'A primeira imagem é a capa do produto. Segure e arraste para '
          'reordenar.',
          style: TextStyle(color: context.appColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: images.isEmpty
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Nenhuma imagem adicionada.',
                          style: TextStyle(color: context.appColors.muted),
                        ),
                      )
                    : ReorderableListView.builder(
                        scrollDirection: Axis.horizontal,
                        buildDefaultDragHandles: false,
                        itemCount: images.length,
                        onReorder: _reorder,
                        itemBuilder: (context, index) {
                          final path = images[index];
                          return ReorderableDragStartListener(
                            key: ValueKey('$path-$index'),
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                      width: 80,
                                      height: 80,
                                      child: CatalogImage(path: path),
                                    ),
                                  ),
                                  if (index == 0)
                                    Positioned(
                                      left: 4,
                                      bottom: 4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: const Text(
                                          'CAPA',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Positioned(
                                    right: 2,
                                    top: 2,
                                    child: GestureDetector(
                                      onTap: () => _removeAt(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: atLimit ? null : () => _addImage(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 72,
                  height: 80,
                  decoration: BoxDecoration(
                    color: atLimit
                        ? context.cs.surfaceContainerHigh
                        : context.cs.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: atLimit
                          ? context.cs.outlineVariant
                          : context.cs.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    Icons.add_a_photo_outlined,
                    color: atLimit
                        ? context.appColors.muted
                        : context.cs.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
