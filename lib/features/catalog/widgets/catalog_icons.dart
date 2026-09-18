import 'package:flutter/material.dart';

/// Ícones disponíveis para o usuário escolher manualmente em produtos e
/// categorias (tela "Aparência"). A chave (String) é o que fica salvo no
/// banco em `iconName` — nunca salve o `IconData` em si, porque ele não é
/// serializável de forma estável entre versões do Flutter.
const Map<String, IconData> kCatalogIcons = {
  'inventory': Icons.inventory_2_outlined,
  'drink': Icons.local_drink_outlined,
  'liquor': Icons.liquor_outlined,
  'cleaning': Icons.cleaning_services_outlined,
  'soap': Icons.soap_outlined,
  'kitchen': Icons.kitchen_outlined,
  'fastfood': Icons.fastfood_outlined,
  'egg': Icons.egg_outlined,
  'icecream': Icons.icecream_outlined,
  'grocery': Icons.local_grocery_store_outlined,
  'bag': Icons.shopping_bag_outlined,
  'spa': Icons.spa_outlined,
  'fruit': Icons.eco_outlined,
  'bakery': Icons.bakery_dining_outlined,
  'meat': Icons.set_meal_outlined,
  'dairy': Icons.icecream,
  'frozen': Icons.ac_unit,
  'pet': Icons.pets_outlined,
  'baby': Icons.child_friendly_outlined,
  'electronics': Icons.devices_other_outlined,
  'tools': Icons.build_outlined,
  'stationery': Icons.edit_note_outlined,
  'book': Icons.menu_book_outlined,
  'toy': Icons.toys_outlined,
  'category': Icons.category_outlined,
  'box': Icons.all_inbox_outlined,
};

/// Paleta de cores disponível para combinar com um ícone escolhido
/// manualmente, e também usada pelo ícone automático (determinístico por
/// nome). O que é salvo no banco (`iconColorIndex`) é o ÍNDICE nesta
/// lista, não um valor ARGB — assim não dependemos de nenhuma API de
/// serialização de `Color` que possa mudar entre versões do Flutter.
const List<Color> kAvatarColors = [
  Color(0xFF5C6BC0), // indigo
  Color(0xFF26A69A), // teal
  Color(0xFFEF6C00), // orange
  Color(0xFF8E24AA), // purple
  Color(0xFF00897B), // teal escuro
  Color(0xFFD81B60), // pink
  Color(0xFF3949AB), // indigo escuro
  Color(0xFF43A047), // green
  Color(0xFF6D4C41), // brown
  Color(0xFF039BE5), // light blue
];

Color avatarColorAt(int? index) {
  if (index == null || index < 0) return kAvatarColors.first;
  return kAvatarColors[index % kAvatarColors.length];
}

IconData? catalogIconFor(String? name) {
  if (name == null) return null;
  return kCatalogIcons[name];
}

/// Calcula um ícone + cor determinísticos a partir de um nome (produto ou
/// categoria), usados como aparência automática quando não há imagem nem
/// ícone escolhido manualmente. Mesmo nome = sempre a mesma combinação.
class AutoAppearance {
  final IconData icon;
  final Color color;

  const AutoAppearance(this.icon, this.color);
}

const List<IconData> _autoIconPool = [
  Icons.inventory_2_outlined,
  Icons.local_drink_outlined,
  Icons.liquor_outlined,
  Icons.cleaning_services_outlined,
  Icons.soap_outlined,
  Icons.kitchen_outlined,
  Icons.fastfood_outlined,
  Icons.egg_outlined,
  Icons.icecream_outlined,
  Icons.local_grocery_store_outlined,
  Icons.shopping_bag_outlined,
  Icons.spa_outlined,
];

AutoAppearance autoAppearanceFor(String name) {
  final key = name.isEmpty ? '?' : name;
  var hash = 0;
  for (final unit in key.toLowerCase().trim().codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  final color = kAvatarColors[hash % kAvatarColors.length];
  final icon = _autoIconPool[(hash ~/ kAvatarColors.length) % _autoIconPool.length];
  return AutoAppearance(icon, color);
}
