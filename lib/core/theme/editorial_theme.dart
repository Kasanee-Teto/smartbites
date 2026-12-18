import 'package:budget_bites/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Tonal surfaces for the editorial layouts, with readable dark-mode equivalents.
class EditorialTheme {
  EditorialTheme.of(BuildContext context)
    : theme = Theme.of(context),
      dark = Theme.of(context).brightness == Brightness.dark;

  final ThemeData theme;
  final bool dark;

  Color get background => dark ? theme.colorScheme.surface : AppColors.warmSage;
  Color get surface =>
      dark ? theme.colorScheme.surfaceContainerLow : Colors.white;
  Color get sage => dark ? const Color(0xFF253D28) : AppColors.paleSage;
  Color get soft => dark ? const Color(0xFF202E23) : AppColors.softSage;
  Color get green => dark ? const Color(0xFFA3DB9A) : AppColors.forest;
  Color get ink => dark ? const Color(0xFFEAF2E5) : AppColors.ink;
  Color get muted => dark ? const Color(0xFFBDCAB8) : AppColors.mutedInk;
  Color get border => dark ? const Color(0xFF455445) : AppColors.hairline;
  Color get water => dark ? const Color(0xFF17384D) : AppColors.sky;
  Color get blue => dark ? const Color(0xFFAFD9FF) : AppColors.hydrationBlue;

  TextStyle heading({double size = 22}) =>
      theme.textTheme.headlineSmall!.copyWith(
        fontSize: size,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: ink,
      );
}
