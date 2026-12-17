import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palettes.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_top_bar.dart';

/// Tela para escolher a cor principal do app e o modo claro/escuro.
/// A escolha é aplicada na hora e fica salva no aparelho.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const AppTopBar(title: 'Aparência'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle('Cor principal'),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 16,
                children: [
                  for (var i = 0; i < kAppPalettes.length; i++)
                    _PaletteOption(
                      palette: kAppPalettes[i],
                      selected: settings.paletteIndex == i,
                      onTap: () => controller.setPalette(i),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle('Tema'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Claro'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Escuro'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.phone_android),
                  label: Text('Sistema'),
                ),
              ],
              selected: {settings.mode},
              onSelectionChanged: (value) => controller.setMode(value.first),
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle('Pré-visualização'),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.cs.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: context.cs.onPrimaryContainer,
                ),
              ),
              title: const Text(
                'Produto de exemplo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'SKU-0001 · Em estoque',
                style: textTheme.bodySmall?.copyWith(
                  color: context.appColors.muted,
                ),
              ),
              trailing: Text(
                r'R$ 49,90',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: context.cs.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add_shopping_cart_outlined),
            label: const Text('Adicionar ao carrinho'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: context.appColors.muted,
        ),
      ),
    );
  }
}

class _PaletteOption extends StatelessWidget {
  const _PaletteOption({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? palette.seed : Colors.transparent,
                  width: 2,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.seed,
                  shape: BoxShape.circle,
                ),
                child: selected
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : null,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              palette.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
