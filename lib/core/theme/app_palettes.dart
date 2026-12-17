import 'package:flutter/material.dart';

/// Uma opção de cor principal do app. Todo o resto do esquema de cores
/// (botões, destaques, fundos, cards) é derivado automaticamente desta
/// cor pelo Material 3 (`ColorScheme.fromSeed`).
class AppPalette {
  const AppPalette(this.name, this.seed);

  final String name;
  final Color seed;
}

/// Cores disponíveis na tela "Aparência". Para adicionar uma nova opção,
/// basta incluir mais um item nesta lista.
const List<AppPalette> kAppPalettes = [
  AppPalette('Índigo', Color(0xFF3F51B5)),
  AppPalette('Azul', Color(0xFF1E88E5)),
  AppPalette('Turquesa', Color(0xFF00897B)),
  AppPalette('Verde', Color(0xFF2E7D32)),
  AppPalette('Laranja', Color(0xFFEF6C00)),
  AppPalette('Vermelho', Color(0xFFC62828)),
  AppPalette('Rosa', Color(0xFFD81B60)),
  AppPalette('Roxo', Color(0xFF7B1FA2)),
  AppPalette('Grafite', Color(0xFF455A64)),
];
