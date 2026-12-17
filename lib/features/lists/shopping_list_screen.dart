import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../data/repositories/shopping_lists_repository.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/entities/shopping_list.dart';
import '../../providers/providers.dart';
import '../reminders/widgets/product_picker_sheet.dart';
import '../reminders/widgets/reminder_ui.dart';
import 'providers/lists_providers.dart';
import 'widgets/list_ui.dart';

/// Uma lista de compras: itens com check, orçamento, adicionar item livre
/// ou do catálogo, enviar ao carrinho e compartilhar.
class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key, required this.listId});

  final String listId;

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  final _quickController = TextEditingController();
  final _quickFocus = FocusNode();
  bool _bySection = false;

  /// Itens apagados por deslizar: escondidos na hora (antes do banco
  /// confirmar), para o Dismissible sair da tela sem erro.
  final _hidden = <String>{};

  @override
  void dispose() {
    _quickController.dispose();
    _quickFocus.dispose();
    super.dispose();
  }

  ShoppingListsRepository get _repo =>
      ref.read(shoppingListsRepositoryProvider);

  // ---- Ações ----------------------------------------------------------------

  Future<void> _quickAdd() async {
    final text = _quickController.text.trim();
    if (text.isEmpty) {
      await showItemEditorSheet(context, listId: widget.listId);
      return;
    }
    await _repo.addFreeItemsFromText(widget.listId, text);
    _quickController.clear();
    _quickFocus.requestFocus();
  }

  Future<void> _addFromCatalog(List<ShoppingListItem> items) async {
    final current = [
      for (final i in items.where((i) => i.isFromCatalog))
        ReminderOrderItem(
          productId: i.productId!,
          name: i.name,
          sku: i.sku ?? '',
          unitPrice: i.unitPrice ?? 0,
          unit: i.unit ?? 'un',
          quantity: i.quantity.ceil() < 1 ? 1 : i.quantity.ceil(),
        ),
    ];
    final result = await showProductPickerSheet(context, current: current);
    if (result == null) return;
    await _repo.syncCatalogItems(widget.listId, [
      for (final r in result)
        CatalogSelection(
          productId: r.productId,
          name: r.name,
          sku: r.sku,
          unitPrice: r.unitPrice,
          unit: r.unit,
          quantity: r.quantity,
        ),
    ]);
  }

  Future<void> _pasteList() async {
    final text = await showTextInputDialog(
      context,
      title: 'Colar lista',
      message: 'Um item por linha. Ex.: "2 feijão", "leite x2".',
      hint: '- arroz 5kg\n- 2 feijão\n- óleo',
      confirmLabel: 'Adicionar',
    );
    if (text == null || text.trim().isEmpty) return;
    final count = await _repo.addFreeItemsFromText(widget.listId, text);
    _snack('$count item(ns) adicionados.');
  }

  Future<void> _sendToCart() async {
    final result = await _repo.sendToCart(widget.listId, onlyUnchecked: false);
    if (!mounted) return;
    final parts = <String>[
      result.added == 0
          ? 'Nenhum produto do catálogo nesta lista.'
          : '${result.added} produto(s) enviados ao carrinho.',
      if (result.freeItems > 0)
        '${result.freeItems} item(ns) de texto livre ficam só na lista.',
      if (result.missing.isNotEmpty)
        'Fora do catálogo: ${result.missing.join(', ')}.',
    ];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(parts.join(' ')),
        action: result.added > 0
            ? SnackBarAction(
                label: 'Ver carrinho',
                onPressed: () => context.go('/cart'),
              )
            : null,
      ),
    );
  }

  Future<void> _restore(List<ShoppingListItem> items) async {
    if (items.every((i) => !i.checked)) {
      _snack('Nenhum item marcado.');
      return;
    }
    await _repo.uncheckAll(widget.listId);
    _snack('Lista restaurada — tudo desmarcado para a próxima compra.');
  }

  Future<void> _deleteItem(ShoppingListItem item) async {
    setState(() => _hidden.add(item.id));
    await _repo.deleteItem(item);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${item.name}" removido.'),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () async {
            await _repo.restoreItem(item);
            if (mounted) setState(() => _hidden.remove(item.id));
          },
        ),
      ),
    );
  }

  Future<void> _onMenu(
    String value,
    ShoppingList list,
    List<ShoppingListItem> items,
  ) async {
    switch (value) {
      case 'edit':
        await showListEditorSheet(context, existing: list);
      case 'paste':
        await _pasteList();
      case 'copy':
        await copyListText(context, list, items);
      case 'schedule':
        final catalogItems = [
          for (final i in items.where((i) => i.isFromCatalog))
            ReminderOrderItem(
              productId: i.productId!,
              name: i.name,
              sku: i.sku ?? '',
              unitPrice: i.unitPrice ?? 0,
              unit: i.unit ?? 'un',
              quantity: i.quantity.ceil() < 1 ? 1 : i.quantity.ceil(),
            ),
        ];
        if (catalogItems.isEmpty) {
          _snack(
            'Para agendar a compra, adicione itens do catálogo à lista.',
          );
          return;
        }
        await startNewReminder(
          context,
          kind: ReminderKind.order,
          initialItems: catalogItems,
        );
      case 'clearChecked':
        final ok = await showConfirmDialog(
          context,
          title: 'Apagar itens marcados?',
          message: 'Os itens já marcados saem da lista.',
          confirmLabel: 'Apagar',
          destructive: true,
        );
        if (ok) await _repo.deleteCheckedItems(widget.listId);
      case 'duplicate':
        final newId = await _repo.duplicateList(list);
        if (mounted) context.pushReplacement('/home/list/$newId');
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Excluir lista?',
          message: '"${list.name}" e todos os itens serão apagados.',
          confirmLabel: 'Excluir',
          destructive: true,
        );
        if (ok) {
          await _repo.deleteList(list.id);
          if (mounted) context.pop();
        }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---- UI -------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(shoppingListByIdProvider(widget.listId));
    final itemsAsync = ref.watch(listItemsProvider(widget.listId));
    final list = listAsync.value;

    if (listAsync.isLoading && list == null) {
      return const Scaffold(
        appBar: AppTopBar(title: 'Lista'),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (list == null) {
      return const Scaffold(
        appBar: AppTopBar(title: 'Lista'),
        body: Center(child: Text('Esta lista não existe mais.')),
      );
    }

    final items = (itemsAsync.value ?? const <ShoppingListItem>[])
        .where((i) => !_hidden.contains(i.id))
        .toList();

    return Scaffold(
      appBar: AppTopBar(
        title: list.name,
        actions: [
          IconButton(
            tooltip: 'Compartilhar',
            icon: const Icon(Icons.share_outlined),
            onPressed: items.isEmpty
                ? null
                : () => showShareListSheet(context, ref, list, items),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => _onMenu(v, list, items),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar lista')),
              PopupMenuItem(value: 'paste', child: Text('Colar lista')),
              PopupMenuItem(value: 'copy', child: Text('Copiar texto')),
              PopupMenuItem(value: 'schedule', child: Text('Agendar compra')),
              PopupMenuItem(
                value: 'clearChecked',
                child: Text('Apagar itens marcados'),
              ),
              PopupMenuItem(value: 'duplicate', child: Text('Duplicar lista')),
              PopupMenuItem(value: 'delete', child: Text('Excluir lista')),
            ],
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (_) => _buildBody(list, items),
      ),
      bottomNavigationBar: _buildBottomBar(items),
    );
  }

  Widget _buildBody(ShoppingList list, List<ShoppingListItem> items) {
    final colors = context.appColors;
    final pending = items.where((i) => !i.checked).toList();
    final done = items.where((i) => i.checked).toList();
    final hasSections = items.any((i) => i.section != null);

    final children = <Widget>[
      _TotalsCard(list: list, items: items),
      const SizedBox(height: 12),
    ];

    if (items.isEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
          child: Column(
            children: [
              Icon(
                Icons.playlist_add,
                size: 56,
                color: colors.muted.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 12),
              Text(
                'Lista vazia.\nDigite um item abaixo (ex.: "2 leite"), '
                'escolha do catálogo ou cole uma lista do WhatsApp.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pasteList,
                icon: const Icon(Icons.content_paste),
                label: const Text('Colar lista'),
              ),
            ],
          ),
        ),
      );
    } else {
      if (hasSections && pending.isNotEmpty) {
        children.add(
          Align(
            alignment: Alignment.centerRight,
            child: FilterChip(
              avatar: const Icon(Icons.view_list_outlined, size: 18),
              label: const Text('Agrupar por setor'),
              selected: _bySection,
              onSelected: (v) => setState(() => _bySection = v),
            ),
          ),
        );
        children.add(const SizedBox(height: 4));
      }

      if (_bySection && hasSections) {
        final groups = <String, List<ShoppingListItem>>{};
        for (final i in pending) {
          groups.putIfAbsent(i.section ?? 'Sem setor', () => []).add(i);
        }
        final order = [...kSections, 'Sem setor'];
        for (final section in order) {
          final g = groups[section];
          if (g == null) continue;
          children.add(_Header('$section (${g.length})'));
          children.add(_ItemsCard(items: g, onDelete: _deleteItem));
        }
      } else if (pending.isNotEmpty) {
        children.add(_ItemsCard(items: pending, onDelete: _deleteItem));
      }

      if (done.isNotEmpty) {
        children.add(_Header('No carrinho (${done.length})'));
        children.add(_ItemsCard(items: done, onDelete: _deleteItem));
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: children,
    );
  }

  Widget _buildBottomBar(List<ShoppingListItem> items) {
    final hasCatalog = items.any((i) => i.isFromCatalog);
    final hasChecked = items.any((i) => i.checked);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: context.appColors.card,
          border: Border(top: BorderSide(color: context.appColors.cardBorder)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _quickController,
                    focusNode: _quickFocus,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: 'Adicionar item… ex.: 2 leite',
                      isDense: true,
                      prefixIcon: Icon(Icons.add),
                    ),
                    onSubmitted: (_) => _quickAdd(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Do catálogo',
                  icon: const Icon(Icons.storefront_outlined),
                  onPressed: () => _addFromCatalog(items),
                ),
                IconButton.filled(
                  tooltip: 'Adicionar',
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: _quickAdd,
                ),
              ],
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasChecked ? () => _restore(items) : null,
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: const Text('Restaurar lista'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: hasCatalog ? _sendToCart : null,
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: const Text('Enviar ao carrinho'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Peças da tela
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: context.appColors.muted,
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.list, required this.items});

  final ShoppingList list;
  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final colors = context.appColors;
    final total = items.fold<double>(0, (s, i) => s + i.subtotal);
    final checkedTotal = items
        .where((i) => i.checked)
        .fold<double>(0, (s, i) => s + i.subtotal);
    final checked = items.where((i) => i.checked).length;
    final budget = list.budget;
    final ratio = budget == null || budget <= 0 ? null : total / budget;
    final barColor = ratio == null
        ? cs.primary
        : ratio > 1
        ? cs.error
        : ratio >= 0.8
        ? colors.warning
        : colors.success;

    String? alert;
    if (ratio != null && budget != null) {
      if (ratio > 1) {
        alert = 'Passou do orçamento em ${formatMoney(total - budget)}';
      } else if (ratio >= 0.8) {
        alert =
            'Passou de 80% do orçamento · restam ${formatMoney(budget - total)}';
      } else {
        alert = 'Restam ${formatMoney(budget - total)} do orçamento';
      }
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: 'Itens pegos',
                    value: '$checked de ${items.length}',
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: 'No carrinho',
                    value: formatMoney(checkedTotal),
                  ),
                ),
                Expanded(
                  child: _Stat(
                    label: budget == null ? 'Total estimado' : 'Orçamento',
                    value: budget == null
                        ? formatMoney(total)
                        : '${formatMoney(total)} / ${formatMoney(budget)}',
                    highlight: true,
                  ),
                ),
              ],
            ),
            if (ratio != null || items.isNotEmpty) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 7,
                  value: ratio != null
                      ? ratio.clamp(0.0, 1.0)
                      : (items.isEmpty ? 0 : checked / items.length),
                  color: barColor,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
              ),
            ],
            if (alert != null) ...[
              const SizedBox(height: 6),
              Text(
                alert,
                style: TextStyle(
                  fontSize: 12,
                  color: ratio != null && ratio >= 0.8 ? barColor : colors.muted,
                  fontWeight: ratio != null && ratio >= 0.8
                      ? FontWeight.w600
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: context.appColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: highlight ? context.cs.primary : null,
          ),
        ),
      ],
    );
  }
}

class _ItemsCard extends ConsumerWidget {
  const _ItemsCard({required this.items, required this.onDelete});

  final List<ShoppingListItem> items;
  final Future<void> Function(ShoppingListItem) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 52),
            _ItemRow(item: items[i], onDelete: onDelete),
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  const _ItemRow({required this.item, required this.onDelete});

  final ShoppingListItem item;
  final Future<void> Function(ShoppingListItem) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = context.cs;
    final colors = context.appColors;
    final checked = item.checked;

    final details = <String>[
      quantityLabel(item),
      if (item.unitPrice != null) '${formatMoney(item.unitPrice!)}/un',
      if (item.section != null) item.section!,
    ];

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: cs.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline, color: cs.onError),
      ),
      onDismissed: (_) => onDelete(item),
      child: InkWell(
        onTap: () =>
            showItemEditorSheet(context, listId: item.listId, existing: item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
          child: Row(
            children: [
              Checkbox(
                value: checked,
                onChanged: (v) => ref
                    .read(shoppingListsRepositoryProvider)
                    .setChecked(item, v ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                decoration: checked
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: checked ? colors.muted : null,
                              ),
                            ),
                          ),
                          if (item.isFromCatalog) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: cs.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'catálogo',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: cs.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        details.join(' · '),
                        style: TextStyle(fontSize: 12, color: colors.muted),
                      ),
                    ],
                  ),
                ),
              ),
              if (item.unitPrice != null)
                Text(
                  formatMoney(item.subtotal),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: checked ? colors.muted : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
