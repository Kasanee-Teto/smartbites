import 'package:flutter/material.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    this.assetPath = '',
    this.name = 'Rani',
    this.diameter = 90,
    super.key,
  });
  final String assetPath;
  final String name;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? 'R'
        : trimmed.characters.first.toUpperCase();
    final fallback = ColoredBox(
      color: colors.surfaceContainerLowest,
      child: Center(
        child: Text(
          initial,
          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700),
        ),
      ),
    );
    return ExcludeSemantics(
      child: ClipOval(
        child: SizedBox.square(
          dimension: diameter,
          child: assetPath.trim().isEmpty
              ? fallback
              : Image.asset(
                  assetPath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}
