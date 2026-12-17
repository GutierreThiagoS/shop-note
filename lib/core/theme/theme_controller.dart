import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_palettes.dart';

/// Preferências de aparência escolhidas pelo usuário.
@immutable
class ThemeSettings {
  const ThemeSettings({this.paletteIndex = 0, this.mode = ThemeMode.light});

  final int paletteIndex;
  final ThemeMode mode;

  AppPalette get palette =>
      kAppPalettes[paletteIndex.clamp(0, kAppPalettes.length - 1)];

  ThemeSettings copyWith({int? paletteIndex, ThemeMode? mode}) {
    return ThemeSettings(
      paletteIndex: paletteIndex ?? this.paletteIndex,
      mode: mode ?? this.mode,
    );
  }
}

/// Guarda a cor e o modo (claro/escuro/sistema) no SharedPreferences, para
/// que a escolha continue valendo quando o app for aberto de novo.
class ThemeController extends StateNotifier<ThemeSettings> {
  ThemeController() : super(const ThemeSettings()) {
    _load();
  }

  static const _kPaletteKey = 'theme.paletteIndex';
  static const _kModeKey = 'theme.mode';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final paletteIndex = prefs.getInt(_kPaletteKey) ?? 0;
    final modeIndex = prefs.getInt(_kModeKey) ?? ThemeMode.light.index;
    state = ThemeSettings(
      paletteIndex: paletteIndex.clamp(0, kAppPalettes.length - 1),
      mode: ThemeMode.values[modeIndex.clamp(0, ThemeMode.values.length - 1)],
    );
  }

  Future<void> setPalette(int index) async {
    state = state.copyWith(paletteIndex: index);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kPaletteKey, index);
  }

  Future<void> setMode(ThemeMode mode) async {
    state = state.copyWith(mode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kModeKey, mode.index);
  }
}

final themeControllerProvider =
    StateNotifierProvider<ThemeController, ThemeSettings>(
      (ref) => ThemeController(),
    );
