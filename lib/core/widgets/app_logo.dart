// Owner: Louis | FR: FR-01, FR-03

import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 48.0,
    this.excludeFromSemantics = false,
  });
  final double size;
  final bool excludeFromSemantics;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/images/logos/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) {
        // Fallback ikon ramah lingkungan jika aset gambar belum tersedia
        return Icon(
          Icons.eco,
          size: size,
          color: Theme.of(context).colorScheme.primary,
        );
      },
    );

    if (excludeFromSemantics) {
      return ExcludeSemantics(child: image);
    }
    return Semantics(label: 'Logo SmartBites', image: true, child: image);
  }
}
