import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/reminder.dart';
import '../../providers/providers.dart';
import 'add_reminder_screen.dart';
import 'providers/reminders_providers.dart';
import 'widgets/reminder_ui.dart';

/// Detalhe de uma tarefa da agenda. Para pedidos agendados, permite mandar
/// a lista inteira para o carrinho com um toque.
class ReminderDetailScreen extends ConsumerStatefulWidget {
  const ReminderDetailScreen({super.key, required this.reminderId});

  final String reminderId;

  @override
  ConsumerState<ReminderDetailScreen> createState() =>
      _ReminderDetailScreenState();
}

class _ReminderDetailScreenState extends ConsumerState<ReminderDetailScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(reminderByIdProvider(widget.reminderId));

    return async.when(
      loading: () => const Scaffold(
        appBar: AppTopBar(title: 'Tarefa'),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: const AppTopBar(title: 'Tarefa'),
        body: Center(child: Text('Erro: $e')),
      ),
      data: (reminder) {
        if (reminder == null) {
          return const Scaffold(
            appBar: AppTopBar(title: 'Tarefa'),
            body: Center(child: Text('Esta tarefa não existe mais.')),
          );
        }
        return _buildContent(context, reminder);
      },
    );
  }

  Widget _buildContent(BuildContext context, Reminder r) {
    final colors = context.appColors;
    final next = r.nextOccurrence();
    final pending = next != null;

    return Scaffold(
      appBar: AppTopBar(
        title: r.kind.label,
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddReminderScreen(existingReminder: r),
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _onMenu(value, r),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'duplicate', child: Text('Duplicar')),
              if (r.done || r.lastCompletedAt != null)
                const PopupMenuItem(value: 'reopen', child: Text('Reabrir')),
              if (r.isRecurring && !r.done)
                const PopupMenuItem(
                  value: 'finish',
                  child: Text('Encerrar repetição'),
                ),
              const PopupMenuItem(value: 'delete', child: Text('Excluir')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _HeaderCard(reminder: r, next: next),
          if (r.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _Section(
              icon: Icons.notes_outlined,
              title: 'Observações',
              child: Text(r.notes!),
            ),
          ],
          if (r.kind == ReminderKind.order) ...[
            const SizedBox(height: 12),
            _OrderSection(reminder: r),
          ],
          if (r.kind == ReminderKind.visit) ...[
            const SizedBox(height: 12),
            _VisitSection(reminder: r),
          ],
          if (r.kind == ReminderKind.checklist) ...[
            const SizedBox(height: 12),
            _ChecklistSection(reminder: r),
          ],
          if (r.isRecurring && pending) ...[
            const SizedBox(height: 12),
            _Section(
              icon: Icons.event_repeat_outlined,
              title: 'Próximas datas',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in r.recurrence.occurrencesBetween(
                    r.dateTime,
                    next!,
                    next!.add(const Duration(days: 400)),
                    limit: 6,
                  ))
                    Chip(
                      label: Text(
                        '${formatDayLabel(d)} ${formatTime(d)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          ],
          if (!pending) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: colors.success),
                const SizedBox(width: 6),
                Text(
                  'Tarefa concluída',
                  style: TextStyle(
                    color: colors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: _buildBottomActions(r, next),
        ),
      ),
    );
  }

  Widget _buildBottomActions(Reminder r, DateTime? next) {
    if (next == null) {
      return OutlinedButton.icon(
        onPressed: _busy
            ? null
            : () => ref.read(remindersRepositoryProvider).reopen(r),
        icon: const Icon(Icons.replay),
        label: const Text('Reabrir tarefa'),
      );
    }

    final completeLabel = r.isRecurring
        ? 'Concluir ${formatDayLabel(next).toLowerCase()}'
        : 'Concluir';

    if (r.kind == ReminderKind.order && r.items.isNotEmpty) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _busy ? null : () => _complete(r, next),
              child: Text(completeLabel),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: _busy ? null : () => _sendToCart(r, next),
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Enviar ao carrinho'),
            ),
          ),
        ],
      );
    }

    return FilledButton.icon(
      onPressed: _busy ? null : () => _complete(r, next),
      icon: const Icon(Icons.check),
      label: Text(completeLabel),
    );
  }

  Future<void> _complete(Reminder r, DateTime occurrence) async {
    setState(() => _busy = true);
    await ref.read(remindersRepositoryProvider).completeOccurrence(r, occurrence);
    if (mounted) setState(() => _busy = false);
  }

  /// Adiciona todos os produtos do pedido agendado ao carrinho e conclui a
  /// ocorrência.
  Future<void> _sendToCart(Reminder r, DateTime occurrence) async {
    setState(() => _busy = true);
    final catalog = ref.read(catalogRepositoryProvider);
    final cart = ref.read(cartRepositoryProvider);
    var added = 0;
    final missing = <String>[];
    for (final item in r.items) {
      final product = await catalog.findProductById(item.productId);
      if (product == null) {
        missing.add(item.name);
        continue;
      }
      await cart.addToCart(product, quantity: item.quantity);
      added++;
    }
    await ref
        .read(remindersRepositoryProvider)
        .completeOccurrence(r, occurrence);
    if (!mounted) return;
    setState(() => _busy = false);

    final message = missing.isEmpty
        ? '$added produto(s) adicionados ao carrinho.'
        : '$added produto(s) adicionados. Não encontrados no catálogo: '
              '${missing.join(', ')}.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Ver carrinho',
          onPressed: () => context.go('/cart'),
        ),
      ),
    );
  }

  Future<void> _onMenu(String value, Reminder r) async {
    final repo = ref.read(remindersRepositoryProvider);
    switch (value) {
      case 'duplicate':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AddReminderScreen(
              existingReminder: r.copyWith(
                id: const Uuid().v4(),
                title: '${r.title} (cópia)',
                done: false,
                clearLastCompletedAt: true,
              ),
              isDuplicate: true,
            ),
          ),
        );
      case 'reopen':
        await repo.reopen(r);
      case 'finish':
        final ok = await showConfirmDialog(
          context,
          title: 'Encerrar repetição?',
          message:
              '"${r.title}" não vai mais se repetir nem enviar avisos. '
              'Ela continua no histórico de concluídas.',
          confirmLabel: 'Encerrar',
        );
        if (ok) await repo.save(r.copyWith(done: true));
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Excluir tarefa?',
          message: '"${r.title}" será removida da agenda.',
          confirmLabel: 'Excluir',
          destructive: true,
        );
        if (ok) {
          await repo.delete(r);
          if (mounted) Navigator.of(context).pop();
        }
    }
  }
}

// ---------------------------------------------------------------------------
// Seções
// ---------------------------------------------------------------------------

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.reminder, required this.next});

  final Reminder reminder;
  final DateTime? next;

  @override
  Widget build(BuildContext context) {
    final r = reminder;
    final colors = context.appColors;
    final when = next ?? r.lastCompletedAt ?? r.dateTime;
    final overdue = r.isOverdue;

    Widget line(IconData icon, String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? colors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ReminderKindBadge(kind: r.kind, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    r.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            line(
              overdue ? Icons.error_outline : Icons.event_outlined,
              '${overdue ? 'Atrasado · ' : ''}'
              '${formatDayLabel(when)} às ${formatTime(when)}',
              color: overdue ? context.cs.error : null,
            ),
            line(
              Icons.repeat,
              r.recurrence.describe(r.dateTime),
            ),
            line(
              r.notificationEnabled
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              r.notificationEnabled
                  ? 'Aviso: ${advanceLabel(r.advanceMinutes).toLowerCase()}'
                  : 'Sem notificação',
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: context.appColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _OrderSection extends StatelessWidget {
  const _OrderSection({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final r = reminder;
    final colors = context.appColors;
    if (r.items.isEmpty) {
      return const _Section(
        icon: Icons.shopping_basket_outlined,
        title: 'Produtos',
        child: Text('Nenhum produto na lista. Toque em editar para adicionar.'),
      );
    }
    return _Section(
      icon: Icons.shopping_basket_outlined,
      title: 'Produtos (${r.items.length})',
      child: Column(
        children: [
          for (final item in r.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: context.cs.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: context.cs.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          '${item.sku} · ${formatMoney(item.unitPrice)} / ${item.unit}',
                          style: TextStyle(fontSize: 12, color: colors.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatMoney(item.subtotal),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),
          Row(
            children: [
              Text(
                'Total estimado',
                style: TextStyle(color: colors.muted),
              ),
              const Spacer(),
              Text(
                formatMoney(r.orderTotal),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: context.cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'O preço final é o do catálogo no momento do pedido.',
              style: TextStyle(fontSize: 11, color: colors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitSection extends StatelessWidget {
  const _VisitSection({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final r = reminder;
    Widget row(IconData icon, String label, String? value) {
      if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
      return ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(icon),
        title: Text(label, style: TextStyle(color: context.appColors.muted)),
        subtitle: Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        trailing: IconButton(
          tooltip: 'Copiar',
          icon: const Icon(Icons.copy, size: 18),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('$label copiado.')),
            );
          },
        ),
      );
    }

    final hasAny = [r.clientName, r.address, r.phone]
        .any((v) => v != null && v.trim().isNotEmpty);

    return _Section(
      icon: Icons.storefront_outlined,
      title: 'Visita',
      child: hasAny
          ? Column(
              children: [
                row(Icons.business_outlined, 'Cliente', r.clientName),
                row(Icons.place_outlined, 'Endereço', r.address),
                row(Icons.phone_outlined, 'Telefone', r.phone),
              ],
            )
          : const Text('Sem dados do cliente. Toque em editar para incluir.'),
    );
  }
}

class _ChecklistSection extends ConsumerWidget {
  const _ChecklistSection({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reminder;
    if (r.checklist.isEmpty) {
      return const _Section(
        icon: Icons.checklist,
        title: 'Checklist',
        child: Text('Nenhum item. Toque em editar para adicionar.'),
      );
    }
    final progress = r.checklistDoneCount / r.checklist.length;
    return _Section(
      icon: Icons.checklist,
      title: 'Checklist',
      trailing: Text(
        '${r.checklistDoneCount}/${r.checklist.length}',
        style: TextStyle(color: context.appColors.muted),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, minHeight: 6),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < r.checklist.length; i++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              value: r.checklist[i].done,
              title: Text(
                r.checklist[i].text,
                style: TextStyle(
                  decoration: r.checklist[i].done
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              onChanged: (value) {
                final list = [...r.checklist];
                list[i] = list[i].copyWith(done: value ?? false);
                ref
                    .read(remindersRepositoryProvider)
                    .save(r.copyWith(checklist: list));
              },
            ),
        ],
      ),
    );
  }
}
