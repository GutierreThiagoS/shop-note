import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/reminder.dart';
import '../../providers/providers.dart';
import 'add_reminder_screen.dart';
import 'providers/reminders_providers.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await confirmAndExitApp(context);
      },
      child: Scaffold(
        appBar: const AppTopBar(title: 'Agenda e lembretes'),
        body: remindersAsync.when(
          data: (reminders) {
            if (reminders.isEmpty) {
              return Center(
                child: Text(
                  'Nenhum lembrete cadastrado.\nToque em + para criar o primeiro.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: reminders.length,
              itemBuilder: (context, index) {
                final reminder = reminders[index];
                return _ReminderTile(reminder: reminder);
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Erro: $error')),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddReminderScreen()),
            );
          },
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _ReminderTile extends ConsumerWidget {
  const _ReminderTile({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPast = reminder.isPast && !reminder.done;

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: reminder.done,
          onChanged: (value) {
            ref
                .read(remindersRepositoryProvider)
                .save(reminder.copyWith(done: value ?? false));
          },
        ),
        title: Text(
          reminder.title,
          style: TextStyle(
            decoration: reminder.done ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          DateFormat('dd/MM/yyyy HH:mm').format(reminder.dateTime),
          style: TextStyle(color: isPast ? Colors.red : null),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            if (value == 'edit') {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddReminderScreen(existingReminder: reminder),
                ),
              );
            } else if (value == 'delete') {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Excluir lembrete?',
                message: '"${reminder.title}" será removido da agenda.',
                confirmLabel: 'Excluir',
                destructive: true,
              );
              if (confirmed) {
                await ref.read(remindersRepositoryProvider).delete(reminder);
              }
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(value: 'delete', child: Text('Excluir')),
          ],
        ),
      ),
    );
  }
}
