/// Uma lista de compras do ShopNote.
class ShoppingList {
  const ShoppingList({
    required this.id,
    required this.name,
    this.icon = 'cart',
    this.budget,
    this.position = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String icon;
  final double? budget;
  final int position;
  final DateTime createdAt;
  final DateTime updatedAt;

  ShoppingList copyWith({
    String? name,
    String? icon,
    double? budget,
    bool clearBudget = false,
  }) {
    return ShoppingList(
      id: id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      budget: clearBudget ? null : (budget ?? this.budget),
      position: position,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

/// Um item de lista: texto livre ("Pão francês") ou produto do catálogo.
class ShoppingListItem {
  const ShoppingListItem({
    required this.id,
    required this.listId,
    required this.name,
    this.quantity = 1,
    this.unit,
    this.unitPrice,
    this.productId,
    this.sku,
    this.section,
    this.checked = false,
    this.position = 0,
    required this.createdAt,
  });

  final String id;
  final String listId;
  final String name;
  final double quantity;
  final String? unit;
  final double? unitPrice;
  final String? productId;
  final String? sku;
  final String? section;
  final bool checked;
  final int position;
  final DateTime createdAt;

  bool get isFromCatalog => productId != null;

  /// Preço total estimado do item (0 quando não tem preço).
  double get subtotal => (unitPrice ?? 0) * quantity;

  ShoppingListItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    bool clearUnit = false,
    double? unitPrice,
    bool clearPrice = false,
    String? section,
    bool clearSection = false,
    bool? checked,
  }) {
    return ShoppingListItem(
      id: id,
      listId: listId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: clearUnit ? null : (unit ?? this.unit),
      unitPrice: clearPrice ? null : (unitPrice ?? this.unitPrice),
      productId: productId,
      sku: sku,
      section: clearSection ? null : (section ?? this.section),
      checked: checked ?? this.checked,
      position: position,
      createdAt: createdAt,
    );
  }
}

/// Resumo de uma lista (para os cards da tela inicial).
class ShoppingListSummary {
  const ShoppingListSummary({required this.list, required this.items});

  final ShoppingList list;
  final List<ShoppingListItem> items;

  int get itemCount => items.length;
  int get checkedCount => items.where((i) => i.checked).length;
  double get estimatedTotal => items.fold(0, (s, i) => s + i.subtotal);
  double get checkedTotal =>
      items.where((i) => i.checked).fold(0, (s, i) => s + i.subtotal);
  int get catalogCount => items.where((i) => i.isFromCatalog).length;
}
