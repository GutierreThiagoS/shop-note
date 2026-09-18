import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

enum _ImageSourceChoice { camera, gallery, url }

/// Abre um menu para o usuário escolher a origem de uma imagem (tirar foto,
/// escolher da galeria ou colar uma URL) e retorna o caminho/URL resultante
/// pronto para ser guardado (e exibido depois com [CatalogImage]).
///
/// Retorna `null` se o usuário cancelar em qualquer etapa.
Future<String?> pickCatalogImage(BuildContext context) async {
  final choice = await showModalBottomSheet<_ImageSourceChoice>(
    context: context,
    builder: (context) => const _ImageSourceSheet(),
  );
  if (choice == null) return null;

  switch (choice) {
    case _ImageSourceChoice.camera:
      return _pickAndStore(ImageSource.camera);
    case _ImageSourceChoice.gallery:
      return _pickAndStore(ImageSource.gallery);
    case _ImageSourceChoice.url:
      if (!context.mounted) return null;
      return _promptForUrl(context);
  }
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Adicionar imagem',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tirar foto'),
            onTap: () => Navigator.pop(context, _ImageSourceChoice.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Escolher da galeria'),
            onTap: () => Navigator.pop(context, _ImageSourceChoice.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.link),
            title: const Text('Colar uma URL de imagem'),
            onTap: () => Navigator.pop(context, _ImageSourceChoice.url),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

Future<String?> _pickAndStore(ImageSource source) async {
  final picker = ImagePicker();
  XFile? file;
  try {
    file = await picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );
  } catch (_) {
    // Usuário negou permissão, cancelou, ou o dispositivo não tem
    // câmera/galeria disponível — trata como cancelamento silencioso.
    return null;
  }
  if (file == null) return null;

  final docsDir = await getApplicationDocumentsDirectory();
  final imagesDir = Directory(p.join(docsDir.path, 'catalog_images'));
  if (!await imagesDir.exists()) {
    await imagesDir.create(recursive: true);
  }
  final ext = p.extension(file.path).isNotEmpty ? p.extension(file.path) : '.jpg';
  final destPath = p.join(imagesDir.path, '${const Uuid().v4()}$ext');
  await File(file.path).copy(destPath);
  return destPath;
}

Future<String?> _promptForUrl(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('URL da imagem'),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          hintText: 'https://exemplo.com/imagem.jpg',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final value = controller.text.trim();
            final uri = Uri.tryParse(value);
            final valid =
                uri != null &&
                (uri.scheme == 'http' || uri.scheme == 'https') &&
                uri.host.isNotEmpty;
            Navigator.pop(context, valid ? value : null);
          },
          child: const Text('Adicionar'),
        ),
      ],
    ),
  );
}
