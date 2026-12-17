import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../providers/providers.dart';
import '../../services/backup/backup_service.dart';
import '../reminders/widgets/reminder_ui.dart' show formatDayLabel, formatTime;

/// Backup e restauração dos dados do ShopNote em um arquivo (.json), que o
/// usuário pode guardar no Google Drive, Downloads, enviar por e-mail etc.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  DateTime? _lastBackup;

  @override
  void initState() {
    super.initState();
    _loadLast();
  }

  Future<void> _loadLast() async {
    final last = await ref.read(backupServiceProvider).lastBackupAt();
    if (mounted) setState(() => _lastBackup = last);
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _fileName() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'ShopNote-backup-${n.year}-${two(n.month)}-${two(n.day)}_'
        '${two(n.hour)}${two(n.minute)}.json';
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(backupServiceProvider).exportBytes();
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Salvar backup do ShopNote',
        fileName: _fileName(),
        bytes: bytes,
      );
      if (path == null) {
        _snack('Backup cancelado.');
      } else {
        _snack('Backup salvo.');
        await _loadLast();
      }
    } catch (e) {
      _snack('Não foi possível salvar o backup: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List?> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Escolha o backup do ShopNote',
      type: FileType.any,
      withData: true,
    );
    final file = result?.files.single;
    if (file == null) return null;
    if (file.bytes != null) return file.bytes;
    if (file.path != null) return File(file.path!).readAsBytes();
    return null;
  }

  Future<void> _restore() async {
    final service = ref.read(backupServiceProvider);
    Uint8List? bytes;
    try {
      bytes = await _pickFile();
    } catch (e) {
      _snack('Não foi possível abrir o arquivo: $e');
      return;
    }
    if (bytes == null || !mounted) return;

    BackupSummary summary;
    try {
      summary = service.summarize(bytes);
    } on BackupException catch (e) {
      _snack(e.message);
      return;
    }

    final created = summary.createdAt;
    final ok = await showConfirmDialog(
      context,
      title: 'Restaurar este backup?',
      message:
          '${created == null ? 'Backup' : 'Backup de ${formatDayLabel(created)} às ${formatTime(created)}'}:\n'
          '• ${summary.lists} lista(s) com ${summary.listItems} item(ns)\n'
          '• ${summary.reminders} tarefa(s) da agenda\n'
          '• ${summary.orders} pedido(s) · ${summary.cartItems} item(ns) no carrinho\n'
          '• ${summary.products} produto(s) do catálogo\n\n'
          'Os dados atuais deste aparelho serão SUBSTITUÍDOS.',
      confirmLabel: 'Restaurar',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await service.restore(bytes);
      // Recarrega cores/tema e reagenda os avisos da agenda.
      ref.invalidate(themeControllerProvider);
      await ref.read(remindersRepositoryProvider).rescheduleAll();
      _snack('Backup restaurado.');
    } on BackupException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Erro ao restaurar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final last = _lastBackup;

    return Scaffold(
      appBar: const AppTopBar(title: 'Backup'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    last == null
                        ? Icons.cloud_off_outlined
                        : Icons.cloud_done_outlined,
                    color: last == null ? colors.warning : colors.success,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      last == null
                          ? 'Você ainda não fez nenhum backup neste aparelho.'
                          : 'Último backup: ${formatDayLabel(last)} às ${formatTime(last)}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _backup,
            icon: const Icon(Icons.save_alt),
            label: const Text('Fazer backup agora'),
          ),
          const SizedBox(height: 6),
          Text(
            'Gera um arquivo com suas listas, agenda, carrinho, pedidos, '
            'catálogo e preferências. Escolha onde salvar — dá para '
            'escolher o Google Drive para guardar na nuvem.',
            style: TextStyle(fontSize: 12, color: colors.muted),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.settings_backup_restore),
            label: const Text('Restaurar backup'),
          ),
          const SizedBox(height: 6),
          Text(
            'Escolha um arquivo de backup do ShopNote. Antes de restaurar, '
            'o app mostra o que tem nele e pede confirmação.',
            style: TextStyle(fontSize: 12, color: colors.muted),
          ),
          if (_busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
          const SizedBox(height: 28),
          Card(
            margin: EdgeInsets.zero,
            color: context.cs.primaryContainer.withValues(alpha: 0.4),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Bom saber',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Sua senha e sessão não vão para o arquivo.\n'
                    '• Fotos tiradas pela câmera ficam no aparelho; o backup '
                    'guarda só o caminho delas.\n'
                    '• Para trocar de celular: faça o backup aqui, instale o '
                    'ShopNote no novo, crie a conta e use "Restaurar backup".',
                    style: TextStyle(fontSize: 13, color: colors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
