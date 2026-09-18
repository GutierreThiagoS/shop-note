import 'package:flutter/material.dart';

import 'catalog_icons.dart';
import 'catalog_image.dart';

/// Miniatura visual de um produto ou categoria, com prioridade clara:
/// 1. Se [imagePath] for informado, mostra a foto/URL cadastrada.
/// 2. Senão, se [iconName] for um ícone válido, mostra o ícone + cor
///    escolhidos manualmente pelo usuário.
/// 3. Senão, cai no ícone + cor automáticos (determinísticos por [name]).
///
/// Usado de forma consistente no catálogo, carrinho, detalhe de produto e
/// destaques da tela Início.
class ProductAvatar extends StatelessWidget {
  const ProductAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.borderRadius,
    this.imagePath,
    this.iconName,
    this.iconColorIndex,
  });

  final String name;
  final double size;
  final BorderRadius? borderRadius;
  final String? imagePath;
  final String? iconName;
  final int? iconColorIndex;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(size / 2);

    if (imagePath != null && imagePath!.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: size,
          height: size,
          child: CatalogImage(path: imagePath!),
        ),
      );
    }

    final customIcon = catalogIconFor(iconName);
    final IconData icon;
    final Color color;
    if (customIcon != null) {
      icon = customIcon;
      color = avatarColorAt(iconColorIndex);
    } else {
      final auto = autoAppearanceFor(name);
      icon = auto.icon;
      color = auto.color;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: radius,
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}
