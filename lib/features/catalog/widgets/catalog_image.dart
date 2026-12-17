import 'dart:io';

import 'package:flutter/material.dart';


import '../../../core/theme/app_colors.dart';
/// Um [path] é tratado como imagem de rede quando é uma URL http(s); caso
/// contrário é tratado como um arquivo local (foto tirada com a câmera ou
/// escolhida na galeria, já copiada para a pasta de documentos do app).
bool isNetworkImagePath(String path) {
  final uri = Uri.tryParse(path);
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
}

/// Renderiza uma imagem de produto/categoria vinda de [path], seja ela uma
/// URL ou um arquivo local, com um placeholder discreto em caso de erro
/// (link quebrado, arquivo apagado, etc.) ou enquanto carrega.
class CatalogImage extends StatelessWidget {
  const CatalogImage({super.key, required this.path, this.fit = BoxFit.cover});

  final String path;
  final BoxFit fit;

  Widget _errorPlaceholder(BuildContext context, Object error, StackTrace? stack) {
    return Container(
      color: context.cs.surfaceContainerHigh,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: context.appColors.muted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (path.trim().isEmpty) {
      return _errorPlaceholder(context, 'empty path', null);
    }

    if (isNetworkImagePath(path)) {
      return Image.network(
        path,
        fit: fit,
        errorBuilder: _errorPlaceholder,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            color: context.cs.surfaceContainer,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }

    return Image.file(File(path), fit: fit, errorBuilder: _errorPlaceholder);
  }
}
