import 'dart:io';

import 'package:flutter/services.dart';

/// Um ícone que o usuário pode escolher para o app.
class AppIconOption {
  const AppIconOption(this.id, this.name, this.asset);

  /// Mesmo nome usado no AndroidManifest (".IconA", ".IconB"...).
  final String id;
  final String name;

  /// Prévia mostrada dentro do app.
  final String asset;
}

const List<AppIconOption> kAppIconOptions = [
  AppIconOption('A', 'Sacola', 'assets/app_icons/icon_a.png'),
  AppIconOption('B', 'Carrinho', 'assets/app_icons/icon_b.png'),
  AppIconOption('C', 'Bloco de notas', 'assets/app_icons/icon_c.png'),
  AppIconOption('D', 'Etiqueta', 'assets/app_icons/icon_d.png'),
  AppIconOption('E', 'Mercado', 'assets/app_icons/icon_e.png'),
  AppIconOption('F', 'Monograma', 'assets/app_icons/icon_f.png'),
];

/// Troca o ícone do app na tela inicial (Android). Fala com o código
/// nativo em android/.../MainActivity.kt.
class AppIconService {
  static const _channel = MethodChannel('com.gutierre.shopnote/app_icon');

  /// Trocar ícone só está disponível no Android por enquanto.
  bool get isSupported => Platform.isAndroid;

  Future<String> currentIcon() async {
    if (!isSupported) return 'A';
    try {
      return await _channel.invokeMethod<String>('getIcon') ?? 'A';
    } catch (_) {
      return 'A';
    }
  }

  Future<void> setIcon(String id) async {
    if (!isSupported) return;
    await _channel.invokeMethod<bool>('setIcon', {'name': id});
  }
}
