import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/app_colors.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:flutter/material.dart';

class FeaturedMenuBanner extends StatelessWidget {
  const FeaturedMenuBanner({this.meal, this.onOpenCollection, super.key});

  final Meal? meal;
  final VoidCallback? onOpenCollection;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.forest,
    borderRadius: BorderRadius.circular(AppConstants.radiusXl),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpenCollection,
      child: Stack(
        children: [
          const Positioned.fill(
            child: ExcludeSemantics(child: CustomPaint(painter: _LeafLines())),
          ),
          LayoutBuilder(
            builder: (context, constraints) => Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Menu Pilihan',
                          style: EditorialTheme.of(context)
                              .heading(size: 28)
                              .copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        const Text(
                          '✩ Ide menu untuk hari ini ✩',
                          style: TextStyle(
                            color: Color(0xFFE2F2DC),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (onOpenCollection != null) ...[
                          const SizedBox(height: AppConstants.spaceMd + 4),
                          TextButton(
                            onPressed: onOpenCollection,
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.forest,
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: const Wrap(
                              spacing: 20,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Lihat koleksi',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Container(
                    width: (constraints.maxWidth * .31).clamp(80, 160),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFB9D1A7),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusLg,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AspectRatio(
                      aspectRatio: .84,
                      child: ExcludeSemantics(
                        child: AssetImageWithFallback(
                          assetPath: meal?.imageAsset ?? '',
                          fallbackIcon: Icons.restaurant_outlined,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LeafLines extends CustomPainter {
  const _LeafLines();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x25D5E8C1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final stem = Path()
      ..moveTo(size.width * .55, size.height)
      ..quadraticBezierTo(
        size.width * .8,
        size.height * .65,
        size.width * 1.05,
        size.height * .8,
      );
    canvas.drawPath(stem, paint);
    for (var i = 0; i < 4; i++) {
      final x = size.width * (.66 + i * .1);
      final leaf = Path()
        ..moveTo(x, size.height * .88)
        ..quadraticBezierTo(x - 12, size.height * .5, x + 22, size.height * .4)
        ..quadraticBezierTo(x + 36, size.height * .68, x, size.height * .88);
      canvas.drawPath(leaf, paint);
    }
  }

  @override
  bool shouldRepaint(_LeafLines oldDelegate) => false;
}
