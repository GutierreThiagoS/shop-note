import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/lists_providers.dart';
import 'list_ui.dart';

/// "Minhas listas" na tela inicial.
class HomeListsSection extends ConsumerWidget {
  const HomeListsSection({super.key});

  Future<void> _create(BuildContext context) async {
    final id = await showListEditorSheet(context);
    if (id == null) return;
    // Espera a janela terminar de fechar antes de abrir a lista.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (context.mounted) context.push('/home/list/$id');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(listSummariesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Minhas listas',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: 'Importar lista recebida',
              icon: const Icon(Icons.download_outlined),
              onPressed: () => importListFlow(context, ref),
            ),
            TextButton.icon(
              onPressed: () => _create(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nova lista'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        summaries.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Erro: $e'),
          data: (list) {
            if (list.isEmpty) {
              return Card(
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: () => _create(context),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          Icons.playlist_add,
                          size: 40,
                          color: context.cs.primary,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Crie sua primeira lista',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Mercado da semana, reposição da loja, churrasco… '
                          'com itens livres ou do catálogo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.appColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final s in list)
                  ListSummaryCard(
                    summary: s,
                    onTap: () => context.push('/home/list/${s.list.id}'),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
