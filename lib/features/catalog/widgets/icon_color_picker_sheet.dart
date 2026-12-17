import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'catalog_icons.dart';

class IconColorSelection {
  final String iconName;
  final int colorIndex;

  const IconColorSelection(this.iconName, this.colorIndex);
}

/// Abre um seletor de ícone + cor manual (grade de ícones prontos e paleta
/// de cores), usado como aparência alternativa/fallback de um produto ou
/// categoria quando não há foto cadastrada.
Future<IconColorSelection?> showIconColorPicker(
  BuildContext context, {
  String? initialIconName,
  int? initialColorIndex,
}) {
  return showModalBottomSheet<IconColorSelection>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _IconColorPickerSheet(
      initialIconName: initialIconName,
      initialColorIndex: initialColorIndex,
    ),
  );
}

class _IconColorPickerSheet extends StatefulWidget {
  const _IconColorPickerSheet({this.initialIconName, this.initialColorIndex});

  final String? initialIconName;
  final int? initialColorIndex;

  @override
  State<_IconColorPickerSheet> createState() => _IconColorPickerSheetState();
}

class _IconColorPickerSheetState extends State<_IconColorPickerSheet> {
  late String _iconName;
  late int _colorIndex;

  @override
  void initState() {
    super.initState();
    _iconName = widget.initialIconName ?? kCatalogIcons.keys.first;
    _colorIndex = widget.initialColorIndex ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final color = avatarColorAt(_colorIndex);
    final entries = kCatalogIcons.entries.toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: context.cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Escolher ícone',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(kCatalogIcons[_iconName], color: color, size: 32),
                ),
              ),
              const SizedBox(height: 16),
              Text('Cor', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < kAvatarColors.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _colorIndex = i),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: kAvatarColors[i],
                          shape: BoxShape.circle,
                          border: i == _colorIndex
                              ? Border.all(
                                  color: context.cs.onSurface,
                                  width: 2,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Ícone', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 5,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                      ),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final selected = entry.key == _iconName;
                    return InkWell(
                      onTap: () => setState(() => _iconName = entry.key),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withValues(alpha: 0.18)
                              : context.cs.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(10),
                          border: selected
                              ? Border.all(color: color, width: 2)
                              : null,
                        ),
                        child: Icon(
                          entry.value,
                          color: selected ? color : context.appColors.muted,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(
                  context,
                  IconColorSelection(_iconName, _colorIndex),
                ),
                child: const Text('Usar este ícone'),
              ),
            ],
          ),
        );
      },
    );
  }
}
