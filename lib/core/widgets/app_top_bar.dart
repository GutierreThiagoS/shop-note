import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Topbar padrão usado na maioria das telas do app (Catálogo, Carrinho,
/// Agenda, detalhe/cadastro de produto, lembrete, etc.), para deixar a
/// aparência consistente em vez do AppBar branco padrão do Material. A
/// tela Início tem seu próprio cabeçalho maior (banner com gradiente) e
/// não usa este widget.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.bottom,
  });

  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      leading: leading,
      actions: actions,
      // Cores vêm do tema (mudam com a cor escolhida em "Aparência").
      backgroundColor: context.appColors.header,
      foregroundColor: context.appColors.onHeader,
      elevation: 0,
      centerTitle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}
