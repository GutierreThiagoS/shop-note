import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/entities/reminder.dart';
import '../../catalog/providers/catalog_providers.dart';
import '../../catalog/widgets/product_avatar.dart';
import 'reminder_ui.dart';

/// Abre o seletor de produtos do catálogo para montar um pedido agendado.
/// Devolve a lista final de itens (ou `null` se o usuário cancelar).
Future<List<ReminderOrderItem>?> showProductPickerSheet(
  BuildContext context, {
  required List<ReminderOrderItem> current,
}) {
  return showModalBottomSheet<List<ReminderOrderItem>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _ProductPickerSheet(current: current),
  );
}

class _ProductPickerSheet extends ConsumerStatefulWidget {
  const _ProductPickerSheet({required this.current});

  final List<ReminderOrderItem> current;

  @override
  ConsumerState<_ProductPickerSheet> createState() =>
      _ProductPickerSheetState();
}

class _ProductPickerSheetState extends ConsumerState<_ProductPickerSheet> {
  final _searchController = TextEditingController();
  String _search = '';

  /// productId -> item (mantém a ordem de inclusão).
  late final Map<String, ReminderOrderItem> _selected = {
    for (final i in widget.current) i.productId: i,
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _qty(String productId) => _selected[productId]?.quantity ?? 0;

  void _setQty(Product p, int qty) {
    setState(() {
      if (qty <= 0) {
        _selected.remove(p.id);
      } else {
        _selected[p.id] = ReminderOrderItem(
          productId: p.id,
          name: p.name,
          sku: p.sku,
          unitPrice: p.price,
          unit: p.unit,
          quantity: qty,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(
      productsProvider(
        ProductsQuery(search: _search.trim().isEmpty ? null : _search.trim()),
      ),
    );
    final total = _selected.values.fold<double>(0, (s, i) => s + i.subtotal);
    final count = _selected.values.fold<int>(0, (s, i) => s + i.quantity);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar produto por nome ou código',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _search = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: products.when(
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyAgenda(
                    message: 'Nenhum produto encontrado.',
                    icon: Icons.search_off,
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final p = items[index];
                    final qty = _qty(p.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        margin: EdgeInsets.zero,
                        shape: qty > 0
                            ? RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: context.cs.primary,
                                  width: 1.5,
                                ),
                              )
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              ProductAvatar(
                                name: p.name,
                                size: 44,
                                imagePath: p.coverImage,
                                iconName: p.iconName,
                                iconColorIndex: p.iconColorIndex,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${p.sku} · ${formatMoney(p.price)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.appColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              QuantityStepper(
                                quantity: qty,
                                onChanged: (v) => _setQty(p, v),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro: $e')),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, _selected.values.toList()),
                  child: Text(
                    _selected.isEmpty
                        ? 'Confirmar'
                        : 'Confirmar · $count un. · ${formatMoney(total)}',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stepper compacto (- quantidade +). Com quantidade 0 mostra só o "+".
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
  });

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    if (quantity <= 0) {
      return IconButton.filledTonal(
        tooltip: 'Adicionar',
        icon: const Icon(Icons.add),
        onPressed: () => onChanged(1),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              quantity == 1 ? Icons.delete_outline : Icons.remove,
              size: 18,
              color: cs.onPrimaryContainer,
            ),
            onPressed: () => onChanged(quantity - 1),
          ),
          Text(
            '$quantity',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: cs.onPrimaryContainer,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.add, size: 18, color: cs.onPrimaryContainer),
            onPressed: () => onChanged(quantity + 1),
          ),
        ],
      ),
    );
  }
}
