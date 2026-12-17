import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;

/// Diálogo de confirmação padrão do app (sair do app, deslogar, limpar
/// carrinho, excluir lembrete, etc.). Retorna `true` só se o usuário tocar
/// no botão de confirmação.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Pergunta se o usuário quer realmente sair do app e, em caso positivo,
/// fecha o app (usado no botão físico/gesto de voltar quando não há mais
/// nada para voltar dentro do app).
Future<void> confirmAndExitApp(BuildContext context) async {
  final shouldExit = await showConfirmDialog(
    context,
    title: 'Sair do app?',
    message: 'Deseja realmente sair do App B2B?',
    confirmLabel: 'Sair',
    destructive: true,
  );
  if (shouldExit) {
    await SystemNavigator.pop();
  }
}
