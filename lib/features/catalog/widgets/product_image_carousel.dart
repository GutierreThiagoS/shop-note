import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'catalog_image.dart';
import 'product_avatar.dart';

/// Exibe as imagens de um produto em um slide (PageView) com indicadores,
/// destacado no detalhe do produto. Quando não há nenhuma imagem, cai no
/// ícone/aparência automática ([ProductAvatar]) em tamanho grande.
class ProductImageCarousel extends StatefulWidget {
  const ProductImageCarousel({
    super.key,
    required this.images,
    required this.productName,
    this.iconName,
    this.iconColorIndex,
    this.height = 220,
  });

  final List<String> images;
  final String productName;
  final String? iconName;
  final int? iconColorIndex;
  final double height;

  @override
  State<ProductImageCarousel> createState() => _ProductImageCarouselState();
}

class _ProductImageCarouselState extends State<ProductImageCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return Center(
        child: ProductAvatar(
          name: widget.productName,
          size: widget.height * 0.5,
          iconName: widget.iconName,
          iconColorIndex: widget.iconColorIndex,
        ),
      );
    }

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) {
                return CatalogImage(path: widget.images[index]);
              },
            ),
          ),
        ),
        if (widget.images.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.images.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? context.cs.primary
                        : context.cs.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
