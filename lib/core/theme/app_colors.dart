import 'package:flutter/material.dart';

/// Cores "semânticas" do app que não existem no [ColorScheme] padrão.
///
/// A regra principal do visual está aqui: o [background] (fundo das telas)
/// é sempre um pouco mais escuro e levemente tingido com a cor principal,
/// e o [card] é sempre mais claro que ele, para os cards se destacarem.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.card,
    required this.cardBorder,
    required this.muted,
    required this.header,
    required this.onHeader,
    required this.success,
    required this.warning,
  });

  /// Fundo das telas (Scaffold).
  final Color background;

  /// Fundo dos cards e itens de lista — mais claro que [background].
  final Color card;

  /// Borda sutil dos cards.
  final Color cardBorder;

  /// Textos e ícones secundários (substitui os `Colors.grey.shadeX`).
  final Color muted;

  /// Fundo dos cabeçalhos (topbar e banner da Home).
  final Color header;

  /// Texto/ícones sobre o [header].
  final Color onHeader;

  /// Verde para "em estoque", sucesso etc.
  final Color success;

  /// Laranja para lembretes e avisos.
  final Color warning;

  factory AppColors.fromScheme(ColorScheme cs) {
    final isDark = cs.brightness == Brightness.dark;
    return AppColors(
      background: isDark
          ? cs.surfaceContainerLowest
          : Color.alphaBlend(
              cs.primary.withValues(alpha: 0.05),
              const Color(0xFFEEF0F4),
            ),
      card: isDark ? cs.surfaceContainerHigh : Colors.white,
      cardBorder: cs.outlineVariant.withValues(alpha: isDark ? 0.4 : 0.6),
      muted: cs.onSurfaceVariant,
      header: isDark ? cs.primaryContainer : cs.primary,
      onHeader: isDark ? cs.onPrimaryContainer : cs.onPrimary,
      success: isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
      warning: isDark ? const Color(0xFFFFB74D) : const Color(0xFFEF6C00),
    );
  }

  @override
  AppColors copyWith({
    Color? background,
    Color? card,
    Color? cardBorder,
    Color? muted,
    Color? header,
    Color? onHeader,
    Color? success,
    Color? warning,
  }) {
    return AppColors(
      background: background ?? this.background,
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      muted: muted ?? this.muted,
      header: header ?? this.header,
      onHeader: onHeader ?? this.onHeader,
      success: success ?? this.success,
      warning: warning ?? this.warning,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      header: Color.lerp(header, other.header, t)!,
      onHeader: Color.lerp(onHeader, other.onHeader, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

/// Atalhos: `context.cs.primary`, `context.appColors.card`.
extension ThemeContextX on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}
