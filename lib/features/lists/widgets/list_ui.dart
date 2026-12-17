import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/cart_item.dart';
import '../../../domain/entities/shopping_list.dart';
import '../../../providers/providers.dart';
import '../../../services/sharing/list_share_codec.dart';
import '../../reminders/widgets/reminder_ui.dart' show formatMoney;

// ---------------------------------------------------------------------------
// Ícones, setores e unidades
// ---------------------------------------------------------------------------

const Map<String, IconData> kListIcons = {
  'cart': Icons.shopping_cart_outlined,
  'basket': Icons.shopping_basket_outlined,
  'store': Icons.storefront_outlined,
  'food': Icons.restaurant_outlined,
  'grill': Icons.outdoor_grill_outlined,
  'home': Icons.home_outlined,
  'office': Icons.work_outline,
  'cleaning': Icons.cleaning_services_outlined,
  'pharmacy': Icons.local_pharmacy_outlined,
  'party': Icons.celebration_outlined,
  'pet': Icons.pets_outlined,
  'baby': Icons.child_friendly_outlined,
};

IconData listIconData(String name) =>
    kListIcons[name] ?? Icons.shopping_cart_outlined;

/// Setores do mercado (usados para organizar a lista).
const List<String> kSections = [
  'Hortifruti',
  'Padaria',
  'Açougue',
  'Frios e laticínios',
  'Mercearia',
  'Bebidas',
  'Limpeza',
  'Higiene',
  'Outros',
];

const List<String> kUnits = ['un', 'kg', 'g', 'L', 'cx', 'pct', 'dz'];

/// "2", "1,5"…
String formatQty(double q) {
  if (q == q.roundToDouble()) return q.toInt().toString();
  return q.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');
}

/// "2 un", "1,5 kg", "3".
String quantityLabel(ShoppingListItem item) {
  final q = formatQty(item.quantity);
  return item.unit == null ? q : '$q ${item.unit}';
}

double? parseMoney(String text) {
  final t = text.trim().replaceAll('R\$', '').replaceAll(' ', '');
  if (t.isEmpty) return null;
  // Aceita "1.234,56", "1234,56" e "1234.56".
  final normalized = t.contains(',')
      ? t.replaceAll('.', '').replaceAll(',', '.')
      : t;
  return double.tryParse(normalized);
}

String moneyInput(double? v) =>
    v == null ? '' : v.toStringAsFixed(2).replaceAll('.', ',');

// ---------------------------------------------------------------------------
// Card de lista (tela inicial)
// ---------------------------------------------------------------------------

class ListSummaryCard extends StatelessWidget {
  const ListSummaryCard({super.key, required this.summary, this.onTap});

  final ShoppingListSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final colors = context.appColors;
    final list = summary.list;
    final budget = list.budget;
    final total = summary.estimatedTotal;
    final ratio = budget == null || budget <= 0 ? null : total / budget;
    final barColor = ratio == null
        ? cs.primary
        : ratio > 1
        ? cs.error
        : ratio >= 0.8
        ? colors.warning
        : colors.success;

    final details = <String>[
      summary.itemCount == 0
          ? 'Lista vazia'
          : '${summary.checkedCount} de ${summary.itemCount} itens',
      if (budget != null)
        '${formatMoney(total)} de ${formatMoney(budget)}'
      else if (total > 0)
        formatMoney(total),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      listIconData(list.icon),
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          list.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          details.join(' · '),
                          style: TextStyle(fontSize: 12, color: colors.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.muted),
                ],
              ),
              if (summary.itemCount > 0 || ratio != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    value: ratio != null
                        ? ratio.clamp(0.0, 1.0)
                        : (summary.itemCount == 0
                              ? 0
                              : summary.checkedCount / summary.itemCount),
                    color: barColor,
                    backgroundColor: cs.surfaceContainerHighest,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Criar / editar lista
// ---------------------------------------------------------------------------

/// Abre o formulário de lista. Devolve o id da lista criada (ou da lista
/// editada), ou `null` se cancelou.
Future<String?> showListEditorSheet(
  BuildContext context, {
  ShoppingList? existing,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ListEditorSheet(existing: existing),
  );
}

class _ListEditorSheet extends ConsumerStatefulWidget {
  const _ListEditorSheet({this.existing});

  final ShoppingList? existing;

  @override
  ConsumerState<_ListEditorSheet> createState() => _ListEditorSheetState();
}

class _ListEditorSheetState extends ConsumerState<_ListEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _budget;
  late String _icon;
  String? _error;

  static const _suggestions = [
    'Mercado da semana',
    'Reposição da loja',
    'Churrasco',
    'Farmácia',
    'Material de escritório',
  ];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _budget = TextEditingController(text: moneyInput(widget.existing?.budget));
    _icon = widget.existing?.icon ?? 'cart';
  }

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Dê um nome para a lista');
      return;
    }
    // Fecha o teclado ANTES de fechar a janela: fechar os dois ao mesmo
    // tempo causava o erro vermelho "_dependents.isEmpty".
    FocusScope.of(context).unfocus();
    final budget = parseMoney(_budget.text);
    final repo = ref.read(shoppingListsRepositoryProvider);
    final existing = widget.existing;
    String id;
    if (existing == null) {
      id = await repo.createList(name: name, icon: _icon, budget: budget);
    } else {
      id = existing.id;
      await repo.updateList(
        existing.copyWith(
          name: name,
          icon: _icon,
          budget: budget,
          clearBudget: budget == null,
        ),
      );
    }
    if (mounted) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final isNew = widget.existing == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isNew ? 'Nova lista' : 'Editar lista',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nome da lista',
                hintText: 'Mercado da semana',
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            if (isNew) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in _suggestions)
                    ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      onPressed: () => setState(() => _name.text = s),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Ícone',
              style: TextStyle(
                color: context.appColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in kListIcons.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _icon = entry.key),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _icon == entry.key
                            ? cs.primaryContainer
                            : cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _icon == entry.key
                              ? cs.primary
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        color: _icon == entry.key
                            ? cs.onPrimaryContainer
                            : context.appColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _budget,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Orçamento (opcional)',
                prefixText: 'R\$ ',
                hintText: '200,00',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _save,
              child: Text(isNew ? 'Criar lista' : 'Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Adicionar / editar item de texto livre
// ---------------------------------------------------------------------------

Future<void> showItemEditorSheet(
  BuildContext context, {
  required String listId,
  ShoppingListItem? existing,
  String initialName = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ItemEditorSheet(
      listId: listId,
      existing: existing,
      initialName: initialName,
    ),
  );
}

class _ItemEditorSheet extends ConsumerStatefulWidget {
  const _ItemEditorSheet({
    required this.listId,
    this.existing,
    this.initialName = '',
  });

  final String listId;
  final ShoppingListItem? existing;
  final String initialName;

  @override
  ConsumerState<_ItemEditorSheet> createState() => _ItemEditorSheetState();
}

class _ItemEditorSheetState extends ConsumerState<_ItemEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _qty;
  late final TextEditingController _price;
  String? _unit;
  String? _section;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? widget.initialName);
    _qty = TextEditingController(text: formatQty(e?.quantity ?? 1));
    _price = TextEditingController(text: moneyInput(e?.unitPrice));
    _unit = e?.unit;
    _section = e?.section;
  }

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  void _bumpQty(double delta) {
    final current = double.tryParse(_qty.text.replaceAll(',', '.')) ?? 1;
    final next = (current + delta) < 1 ? 1.0 : current + delta;
    setState(() => _qty.text = formatQty(next));
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Informe o item');
      return;
    }
    FocusScope.of(context).unfocus();
    final qty = double.tryParse(_qty.text.replaceAll(',', '.')) ?? 1;
    final price = parseMoney(_price.text);
    final repo = ref.read(shoppingListsRepositoryProvider);
    final e = widget.existing;
    if (e == null) {
      await repo.addFreeItem(
        listId: widget.listId,
        name: name,
        quantity: qty <= 0 ? 1 : qty,
        unit: _unit,
        unitPrice: price,
        section: _section,
      );
    } else {
      await repo.updateItem(
        e.copyWith(
          name: name,
          quantity: qty <= 0 ? 1 : qty,
          unit: _unit,
          clearUnit: _unit == null,
          unitPrice: price,
          clearPrice: price == null,
          section: _section,
          clearSection: _section == null,
        ),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    FocusScope.of(context).unfocus();
    await ref.read(shoppingListsRepositoryProvider).deleteItem(e);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final e = widget.existing;
    final fromCatalog = e?.isFromCatalog ?? false;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: TextStyle(color: colors.muted, fontWeight: FontWeight.w600),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              e == null ? 'Novo item' : 'Editar item',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (fromCatalog)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Produto do catálogo · ${e!.sku ?? ''}',
                  style: TextStyle(color: colors.muted, fontSize: 12),
                ),
              ),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              readOnly: fromCatalog,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Item',
                hintText: 'Pão francês',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton.filledTonal(
                  icon: const Icon(Icons.remove),
                  onPressed: () => _bumpQty(-1),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _qty,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Quantidade'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  icon: const Icon(Icons.add),
                  onPressed: () => _bumpQty(1),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Preço un.',
                      prefixText: 'R\$ ',
                    ),
                  ),
                ),
              ],
            ),
            if (!fromCatalog) ...[
              label('Unidade'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final u in kUnits)
                    ChoiceChip(
                      label: Text(u),
                      selected: _unit == u,
                      onSelected: (sel) =>
                          setState(() => _unit = sel ? u : null),
                    ),
                ],
              ),
            ],
            label('Setor do mercado (opcional)'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in kSections)
                  ChoiceChip(
                    label: Text(s),
                    selected: _section == s,
                    onSelected: (sel) =>
                        setState(() => _section = sel ? s : null),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (e != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _delete,
                      icon: Icon(Icons.delete_outline, color: context.cs.error),
                      label: Text(
                        'Excluir',
                        style: TextStyle(color: context.cs.error),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(e == null ? 'Adicionar à lista' : 'Salvar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Compartilhar
// ---------------------------------------------------------------------------

/// Texto da lista pronto para o WhatsApp. Com [code], acrescenta o
/// código ShopNote para a outra pessoa importar a lista no app dela.
String buildShareText(
  ShoppingList list,
  List<ShoppingListItem> items, {
  String? code,
}) {
  final buffer = StringBuffer('🛒 *${list.name}*\n');
  final pending = items.where((i) => !i.checked).toList();
  final done = items.where((i) => i.checked).toList();
  for (final i in pending) {
    final price = i.unitPrice == null ? '' : ' — ${formatMoney(i.subtotal)}';
    buffer.writeln('☐ ${i.name} × ${quantityLabel(i)}$price');
  }
  for (final i in done) {
    buffer.writeln('☑ ~${i.name} × ${quantityLabel(i)}~');
  }
  final total = items.fold<double>(0, (s, i) => s + i.subtotal);
  if (total > 0) {
    buffer.writeln('\nTotal estimado: ${formatMoney(total)}');
  }
  if (code != null) {
    buffer.writeln(
      '\n📲 Tem o ShopNote? Copie esta mensagem e toque em '
      '"Importar lista" no app:',
    );
    buffer.write(code);
  } else {
    buffer.write('\nEnviado pelo ShopNote');
  }
  return buffer.toString();
}

/// Abre o WhatsApp com o texto. Se não conseguir, copia o texto.
Future<void> openWhatsAppWithText(BuildContext context, String text) async {
  final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não consegui abrir o WhatsApp. O texto foi copiado — é só colar.',
          ),
        ),
      );
    }
  }
}

Future<void> _copy(BuildContext context, String text, String message) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Menu "Compartilhar" de uma lista.
Future<void> showShareListSheet(
  BuildContext context,
  WidgetRef ref,
  ShoppingList list,
  List<ShoppingListItem> items,
) async {
  final payload = await ref
      .read(shoppingListsRepositoryProvider)
      .buildSharePayload(list);
  final code = ListShareCodec.encode(payload);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.chat_outlined),
            title: const Text('Enviar pelo WhatsApp'),
            subtitle: const Text(
              'Lista em texto + código para importar no ShopNote',
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              openWhatsAppWithText(
                context,
                buildShareText(list, items, code: code),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.notes_outlined),
            title: const Text('Enviar só o texto'),
            subtitle: const Text('Para quem não usa o ShopNote'),
            onTap: () {
              Navigator.pop(sheetContext);
              openWhatsAppWithText(context, buildShareText(list, items));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy_outlined),
            title: const Text('Copiar'),
            subtitle: const Text('Texto + código, para colar onde quiser'),
            onTap: () {
              Navigator.pop(sheetContext);
              _copy(
                context,
                buildShareText(list, items, code: code),
                'Lista copiada.',
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

Future<void> copyListText(
  BuildContext context,
  ShoppingList list,
  List<ShoppingListItem> items,
) => _copy(context, buildShareText(list, items), 'Lista copiada.');

// ---------------------------------------------------------------------------
// Caixa de texto (colar lista / importar)
// ---------------------------------------------------------------------------

Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  String? message,
  String hint = '',
  String confirmLabel = 'OK',
  String initialText = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(
      title: title,
      message: message,
      hint: hint,
      confirmLabel: confirmLabel,
      initialText: initialText,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    this.message,
    required this.hint,
    required this.confirmLabel,
    required this.initialText,
  });

  final String title;
  final String? message;
  final String hint;
  final String confirmLabel;
  final String initialText;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close([String? value]) {
    FocusScope.of(context).unfocus();
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.message != null) ...[
            Text(
              widget.message!,
              style: TextStyle(fontSize: 13, color: context.appColors.muted),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _controller,
            maxLines: 8,
            minLines: 4,
            decoration: InputDecoration(hintText: widget.hint),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _close, child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => _close(_controller.text),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// "Importar lista": cola a mensagem recebida (com código ShopNote) ou uma
/// lista em texto, cria a lista e abre ela.
Future<void> importListFlow(BuildContext context, WidgetRef ref) async {
  var initial = '';
  try {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clip?.text ?? '';
    if (ListShareCodec.containsCode(text)) initial = text;
  } catch (_) {}
  if (!context.mounted) return;

  final text = await showTextInputDialog(
    context,
    title: 'Importar lista',
    message: initial.isNotEmpty
        ? 'Encontrei uma lista do ShopNote copiada. Toque em Importar.'
        : 'Cole aqui a mensagem que você recebeu (com o código '
              'SHOPNOTE1:…) ou uma lista em texto, um item por linha.',
    hint: 'Cole aqui…',
    confirmLabel: 'Importar',
    initialText: initial,
  );
  if (text == null || text.trim().isEmpty || !context.mounted) return;

  final id = await ref
      .read(shoppingListsRepositoryProvider)
      .importFromText(text);
  if (!context.mounted) return;
  if (id == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não encontrei itens nesse texto.')),
    );
    return;
  }
  await Future<void>.delayed(const Duration(milliseconds: 300));
  if (!context.mounted) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Lista importada.')));
  context.push('/home/list/$id');
}

// ---------------------------------------------------------------------------
// Compartilhar carrinho
// ---------------------------------------------------------------------------

String _cartText(SharedListPayload payload, {String? code}) {
  final buffer = StringBuffer('🛒 *${payload.name}*\n');
  var total = 0.0;
  for (final i in payload.items) {
    final subtotal = (i.unitPrice ?? 0) * i.quantity;
    total += subtotal;
    final qty = formatQty(i.quantity);
    buffer.writeln(
      '• ${i.name} × $qty${i.unitPrice == null ? '' : ' — ${formatMoney(subtotal)}'}',
    );
  }
  buffer.writeln('\nTotal: ${formatMoney(total)}');
  if (code != null) {
    buffer.writeln(
      '\n📲 Tem o ShopNote? Copie esta mensagem e toque em '
      '"Importar lista" no app:',
    );
    buffer.write(code);
  }
  return buffer.toString();
}

/// Menu "Compartilhar" do carrinho: enviar para outra pessoa ou salvar
/// como lista.
Future<void> showShareCartSheet(
  BuildContext context,
  WidgetRef ref,
  List<CartItem> cart, {
  String? ownerName,
}) async {
  if (cart.isEmpty) return;
  final repo = ref.read(shoppingListsRepositoryProvider);
  final payload = repo.cartSharePayload(cart, owner: ownerName);
  final code = ListShareCodec.encode(payload);

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.chat_outlined),
            title: const Text('Enviar carrinho pelo WhatsApp'),
            subtitle: const Text(
              'A outra pessoa importa como lista e manda pro carrinho dela',
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              openWhatsAppWithText(context, _cartText(payload, code: code));
            },
          ),
          ListTile(
            leading: const Icon(Icons.copy_outlined),
            title: const Text('Copiar carrinho'),
            onTap: () {
              Navigator.pop(sheetContext);
              _copy(
                context,
                _cartText(payload, code: code),
                'Carrinho copiado.',
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add),
            title: const Text('Salvar como lista'),
            subtitle: const Text('Para repetir esta compra depois'),
            onTap: () async {
              Navigator.pop(sheetContext);
              final now = DateTime.now();
              final id = await repo.saveCartAsList(
                cart,
                'Compra de ${now.day.toString().padLeft(2, '0')}/'
                '${now.month.toString().padLeft(2, '0')}',
              );
              await Future<void>.delayed(const Duration(milliseconds: 300));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Carrinho salvo como lista.'),
                  action: SnackBarAction(
                    label: 'Abrir',
                    onPressed: () => context.go('/home/list/$id'),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
