import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/shopping_list.dart';
import '../../services/sharing/list_share_codec.dart';
import '../local/daos/shopping_lists_dao.dart';
import '../local/database/app_database.dart';
import 'cart_repository.dart';
import 'catalog_repository.dart';

/// Resultado do "Enviar ao carrinho".
class SendToCartResult {
  const SendToCartResult({
    required this.added,
    required this.freeItems,
    required this.missing,
  });

  /// Produtos do catálogo que foram para o carrinho.
  final int added;

  /// Itens de texto livre (não vão para o carrinho).
  final int freeItems;

  /// Produtos que não existem mais no catálogo.
  final List<String> missing;
}

/// Listas de compras do ShopNote, guardadas no banco local (Drift).
class ShoppingListsRepository {
  ShoppingListsRepository({
    required ShoppingListsDao dao,
    required CatalogRepository catalogRepository,
    required CartRepository cartRepository,
  }) : _dao = dao,
       _catalog = catalogRepository,
       _cart = cartRepository;

  final ShoppingListsDao _dao;
  final CatalogRepository _catalog;
  final CartRepository _cart;
  static const _uuid = Uuid();

  // ---- Leitura --------------------------------------------------------------

  Stream<List<ShoppingList>> watchLists() =>
      _dao.watchLists().map((rows) => rows.map(_listFromRow).toList());

  Stream<List<ShoppingListItem>> watchAllItems() =>
      _dao.watchAllItems().map((rows) => rows.map(_itemFromRow).toList());

  Stream<List<ShoppingListItem>> watchItems(String listId) =>
      _dao.watchItems(listId).map((rows) => rows.map(_itemFromRow).toList());

  // ---- Listas ---------------------------------------------------------------

  Future<String> createList({
    required String name,
    String icon = 'cart',
    double? budget,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await _dao.upsertList(
      ShoppingListRowCompanion.insert(
        id: id,
        name: name,
        icon: Value(icon),
        budget: Value(budget),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  Future<void> updateList(ShoppingList list) {
    return _dao.upsertList(
      ShoppingListRowCompanion.insert(
        id: list.id,
        name: list.name,
        icon: Value(list.icon),
        budget: Value(list.budget),
        position: Value(list.position),
        createdAt: list.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteList(String listId) => _dao.deleteList(listId);

  /// Cria uma cópia da lista com todos os itens desmarcados.
  Future<String> duplicateList(ShoppingList list) async {
    final newId = await createList(
      name: '${list.name} (cópia)',
      icon: list.icon,
      budget: list.budget,
    );
    final items = await _dao.getItems(list.id);
    for (final row in items) {
      final item = _itemFromRow(row);
      await _insertItem(
        listId: newId,
        name: item.name,
        quantity: item.quantity,
        unit: item.unit,
        unitPrice: item.unitPrice,
        productId: item.productId,
        sku: item.sku,
        section: item.section,
        position: item.position,
      );
    }
    return newId;
  }

  // ---- Itens ----------------------------------------------------------------

  Future<void> addFreeItem({
    required String listId,
    required String name,
    double quantity = 1,
    String? unit,
    double? unitPrice,
    String? section,
  }) async {
    await _insertItem(
      listId: listId,
      name: name,
      quantity: quantity,
      unit: unit,
      unitPrice: unitPrice,
      section: section,
      position: await _dao.nextItemPosition(listId),
    );
    await _dao.touchList(listId);
  }

  /// Adiciona vários itens de texto livre de uma vez ("Colar lista").
  Future<int> addFreeItemsFromText(String listId, String text) async {
    var count = 0;
    for (final parsed in parseQuickItems(text)) {
      await addFreeItem(
        listId: listId,
        name: parsed.name,
        quantity: parsed.quantity,
      );
      count++;
    }
    return count;
  }

  /// Sincroniza os itens do catálogo da lista com a seleção feita no
  /// seletor de produtos: atualiza quantidades, inclui novos e remove os
  /// que foram tirados. Itens de texto livre não são afetados.
  Future<void> syncCatalogItems(
    String listId,
    List<CatalogSelection> selection,
  ) async {
    final current = (await _dao.getItems(
      listId,
    )).map(_itemFromRow).where((i) => i.isFromCatalog).toList();
    final selectedIds = selection.map((s) => s.productId).toSet();

    for (final item in current) {
      if (!selectedIds.contains(item.productId)) {
        await _dao.deleteItem(item.id);
      }
    }
    for (final s in selection) {
      final existing = current.where((i) => i.productId == s.productId);
      if (existing.isNotEmpty) {
        await updateItem(
          existing.first.copyWith(
            quantity: s.quantity.toDouble(),
            unitPrice: s.unitPrice,
          ),
        );
      } else {
        await _insertItem(
          listId: listId,
          name: s.name,
          quantity: s.quantity.toDouble(),
          unit: s.unit,
          unitPrice: s.unitPrice,
          productId: s.productId,
          sku: s.sku,
          position: await _dao.nextItemPosition(listId),
        );
      }
    }
    await _dao.touchList(listId);
  }

  Future<void> updateItem(ShoppingListItem item) {
    return _dao.upsertItem(_itemToCompanion(item));
  }

  Future<void> setChecked(ShoppingListItem item, bool checked) =>
      _dao.setChecked(item.id, checked);

  Future<void> deleteItem(ShoppingListItem item) => _dao.deleteItem(item.id);

  /// Volta um item apagado (botão "Desfazer").
  Future<void> restoreItem(ShoppingListItem item) =>
      _dao.upsertItem(_itemToCompanion(item));

  /// "Restaurar lista": desmarca tudo para a próxima compra.
  Future<void> uncheckAll(String listId) => _dao.uncheckAll(listId);

  Future<void> deleteCheckedItems(String listId) =>
      _dao.deleteCheckedItems(listId);

  // ---- Ações ----------------------------------------------------------------

  /// Manda os itens do catálogo para o carrinho (os de texto livre ficam
  /// só na lista). Com [onlyUnchecked], ignora os itens já marcados.
  Future<SendToCartResult> sendToCart(
    String listId, {
    bool onlyUnchecked = false,
  }) async {
    final items = (await _dao.getItems(listId)).map(_itemFromRow);
    var added = 0;
    var free = 0;
    final missing = <String>[];
    for (final item in items) {
      if (onlyUnchecked && item.checked) continue;
      if (!item.isFromCatalog) {
        free++;
        continue;
      }
      final product = await _catalog.findProductById(item.productId!);
      if (product == null) {
        missing.add(item.name);
        continue;
      }
      final qty = item.quantity.ceil();
      await _cart.addToCart(product, quantity: qty < 1 ? 1 : qty);
      added++;
    }
    return SendToCartResult(added: added, freeItems: free, missing: missing);
  }

  // ---- Compartilhar / importar ---------------------------------------------

  /// Monta o pacote de compartilhamento de uma lista.
  Future<SharedListPayload> buildSharePayload(ShoppingList list) async {
    final items = (await _dao.getItems(list.id)).map(_itemFromRow).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return SharedListPayload(
      name: list.name,
      icon: list.icon,
      budget: list.budget,
      items: [
        for (final i in items)
          SharedListItem(
            name: i.name,
            quantity: i.quantity,
            unit: i.unit,
            unitPrice: i.unitPrice,
            productId: i.productId,
            sku: i.sku,
            section: i.section,
          ),
      ],
    );
  }

  /// Pacote de compartilhamento a partir do carrinho.
  SharedListPayload cartSharePayload(List<CartItem> cart, {String? owner}) {
    return SharedListPayload(
      name: owner == null || owner.isEmpty
          ? 'Carrinho compartilhado'
          : 'Carrinho de $owner',
      icon: 'cart',
      items: [
        for (final c in cart)
          SharedListItem(
            name: c.product.name,
            quantity: c.quantity.toDouble(),
            unit: c.product.unit,
            unitPrice: c.product.price,
            productId: c.product.id,
            sku: c.product.sku,
          ),
      ],
    );
  }

  /// Cria uma lista nova a partir de um pacote recebido. Produtos que não
  /// existem no catálogo deste aparelho viram itens de texto livre.
  Future<String> importPayload(SharedListPayload payload) async {
    final id = await createList(
      name: payload.name,
      icon: payload.icon,
      budget: payload.budget,
    );
    var position = 0;
    for (final item in payload.items) {
      String? productId = item.productId;
      if (productId != null) {
        final product = await _catalog.findProductById(productId);
        if (product == null) productId = null;
      }
      await _insertItem(
        listId: id,
        name: item.name,
        quantity: item.quantity <= 0 ? 1 : item.quantity,
        unit: item.unit,
        unitPrice: item.unitPrice,
        productId: productId,
        sku: productId == null ? null : item.sku,
        section: item.section,
        position: position++,
      );
    }
    return id;
  }

  /// Importa a partir de um texto colado: se tiver código ShopNote, usa
  /// ele; senão, cada linha vira um item numa lista nova.
  Future<String?> importFromText(String text, {String fallbackName = 'Lista importada'}) async {
    final payload = ListShareCodec.tryDecode(text);
    if (payload != null) return importPayload(payload);
    final parsed = parseQuickItems(text);
    if (parsed.isEmpty) return null;
    return importPayload(
      SharedListPayload(
        name: fallbackName,
        items: [
          for (final p in parsed) SharedListItem(name: p.name, quantity: p.quantity),
        ],
      ),
    );
  }

  /// Salva o carrinho atual como uma lista.
  Future<String> saveCartAsList(List<CartItem> cart, String name) {
    final payload = cartSharePayload(cart);
    return importPayload(
      SharedListPayload(name: name, icon: 'cart', items: payload.items),
    );
  }

  // ---- Internos -------------------------------------------------------------

  Future<void> _insertItem({
    required String listId,
    required String name,
    double quantity = 1,
    String? unit,
    double? unitPrice,
    String? productId,
    String? sku,
    String? section,
    int position = 0,
  }) {
    return _dao.upsertItem(
      ShoppingListItemRowCompanion.insert(
        id: _uuid.v4(),
        listId: listId,
        name: name,
        quantity: Value(quantity),
        unit: Value(unit),
        unitPrice: Value(unitPrice),
        productId: Value(productId),
        sku: Value(sku),
        section: Value(section),
        position: Value(position),
        createdAt: DateTime.now(),
      ),
    );
  }

  ShoppingListItemRowCompanion _itemToCompanion(ShoppingListItem i) {
    return ShoppingListItemRowCompanion.insert(
      id: i.id,
      listId: i.listId,
      name: i.name,
      quantity: Value(i.quantity),
      unit: Value(i.unit),
      unitPrice: Value(i.unitPrice),
      productId: Value(i.productId),
      sku: Value(i.sku),
      section: Value(i.section),
      checked: Value(i.checked),
      position: Value(i.position),
      createdAt: i.createdAt,
    );
  }

  ShoppingList _listFromRow(ShoppingListRow r) => ShoppingList(
    id: r.id,
    name: r.name,
    icon: r.icon,
    budget: r.budget,
    position: r.position,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  ShoppingListItem _itemFromRow(ShoppingListItemRow r) => ShoppingListItem(
    id: r.id,
    listId: r.listId,
    name: r.name,
    quantity: r.quantity,
    unit: r.unit,
    unitPrice: r.unitPrice,
    productId: r.productId,
    sku: r.sku,
    section: r.section,
    checked: r.checked,
    position: r.position,
    createdAt: r.createdAt,
  );
}

/// Produto escolhido no seletor do catálogo.
class CatalogSelection {
  const CatalogSelection({
    required this.productId,
    required this.name,
    required this.sku,
    required this.unitPrice,
    required this.unit,
    required this.quantity,
  });

  final String productId;
  final String name;
  final String sku;
  final double unitPrice;
  final String unit;
  final int quantity;
}

/// Item interpretado de um texto digitado/colado.
class QuickItem {
  const QuickItem(this.name, this.quantity);
  final String name;
  final double quantity;
}

/// Interpreta texto livre em itens. Cada linha (ou parte separada por
/// vírgula) vira um item; um número no começo ou no fim é a quantidade:
/// "2 leite", "leite x2", "- arroz 5kg", "☐ Café × 2".
List<QuickItem> parseQuickItems(String text) {
  final result = <QuickItem>[];
  final parts = text
      .split(RegExp(r'[\n,;]'))
      .map(
        (p) => p
            .replaceFirst(RegExp(r'^\s*([-*•☐☑✓✔]|\d+[.)])\s+'), '')
            .trim(),
      )
      .where((p) => p.isNotEmpty);

  final leading = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(?:x|×)?\s+(.+)$', caseSensitive: false);
  final trailing = RegExp(r'^(.+?)\s*(?:x|×)\s*(\d+(?:[.,]\d+)?)$', caseSensitive: false);

  for (final p in parts) {
    double qty = 1;
    var name = p;
    final a = leading.firstMatch(p);
    final b = trailing.firstMatch(p);
    if (a != null) {
      qty = double.tryParse(a.group(1)!.replaceAll(',', '.')) ?? 1;
      name = a.group(2)!.trim();
    } else if (b != null) {
      name = b.group(1)!.trim();
      qty = double.tryParse(b.group(2)!.replaceAll(',', '.')) ?? 1;
    }
    if (name.isEmpty) continue;
    name = name[0].toUpperCase() + name.substring(1);
    result.add(QuickItem(name, qty <= 0 ? 1 : qty));
  }
  return result;
}
