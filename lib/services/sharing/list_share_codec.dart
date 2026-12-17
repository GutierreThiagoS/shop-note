import 'dart:convert';
import 'dart:io';

/// Um item dentro de uma lista compartilhada.
class SharedListItem {
  const SharedListItem({
    required this.name,
    this.quantity = 1,
    this.unit,
    this.unitPrice,
    this.productId,
    this.sku,
    this.section,
  });

  final String name;
  final double quantity;
  final String? unit;
  final double? unitPrice;
  final String? productId;
  final String? sku;
  final String? section;

  Map<String, dynamic> toJson() => {
    'n': name,
    if (quantity != 1) 'q': quantity,
    if (unit != null) 'u': unit,
    if (unitPrice != null) 'p': unitPrice,
    if (productId != null) 'id': productId,
    if (sku != null) 'sku': sku,
    if (section != null) 's': section,
  };

  factory SharedListItem.fromJson(Map<String, dynamic> j) => SharedListItem(
    name: (j['n'] ?? '').toString(),
    quantity: (j['q'] as num?)?.toDouble() ?? 1,
    unit: j['u'] as String?,
    unitPrice: (j['p'] as num?)?.toDouble(),
    productId: j['id'] as String?,
    sku: j['sku'] as String?,
    section: j['s'] as String?,
  );
}

/// Uma lista (ou carrinho) pronta para ir para outra pessoa.
class SharedListPayload {
  const SharedListPayload({
    required this.name,
    this.icon = 'cart',
    this.budget,
    required this.items,
  });

  final String name;
  final String icon;
  final double? budget;
  final List<SharedListItem> items;
}

/// Transforma uma lista em um "código ShopNote" (texto curto que pode ir
/// numa mensagem de WhatsApp) e de volta.
///
/// Formato: `SHOPNOTE1:` + JSON compactado (gzip) em base64url.
class ListShareCodec {
  ListShareCodec._();

  static const prefix = 'SHOPNOTE1:';
  static final _pattern = RegExp(r'SHOPNOTE1:([A-Za-z0-9_\-]+=*)');

  static String encode(SharedListPayload payload) {
    final json = jsonEncode({
      'n': payload.name,
      'i': payload.icon,
      if (payload.budget != null) 'b': payload.budget,
      'it': payload.items.map((e) => e.toJson()).toList(),
    });
    final zipped = gzip.encode(utf8.encode(json));
    return '$prefix${base64Url.encode(zipped)}';
  }

  /// Procura um código ShopNote dentro de [text] (pode ser a mensagem
  /// inteira do WhatsApp). Devolve `null` se não achar ou se for inválido.
  static SharedListPayload? tryDecode(String text) {
    final match = _pattern.firstMatch(text.replaceAll(RegExp(r'\s'), ''));
    if (match == null) return null;
    try {
      final bytes = gzip.decode(base64Url.decode(match.group(1)!));
      final map = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      return SharedListPayload(
        name: (map['n'] ?? 'Lista importada').toString(),
        icon: (map['i'] ?? 'cart').toString(),
        budget: (map['b'] as num?)?.toDouble(),
        items: ((map['it'] as List?) ?? const [])
            .map((e) => SharedListItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((e) => e.name.trim().isNotEmpty)
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }

  static bool containsCode(String text) =>
      _pattern.hasMatch(text.replaceAll(RegExp(r'\s'), ''));
}
