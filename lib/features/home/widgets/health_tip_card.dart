// Owner: Louis | FR: FR-06

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/widgets/page_dots.dart';
import 'package:flutter/material.dart';

/// Model tip harian untuk kartu geser di Beranda (FR-06).
class HealthTip {
  const HealthTip({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tag,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String tag;
}

/// Kartu Tips Sehat & Hemat yang dapat digeser (PageView + PageDots, FR-06).
class HealthTipCard extends StatefulWidget {
  const HealthTipCard({super.key, this.tips = defaultTips, this.onTapTip});

  final List<HealthTip> tips;
  final VoidCallback? onTapTip;

  static const List<HealthTip> defaultTips = [
    HealthTip(
      title: 'Cek Pantry Sebelum Belanja',
      subtitle: 'Lihat bahan yang mendekati tanggal kedaluwarsa agar dapat diolah lebih dulu.',
      icon: Icons.kitchen_outlined,
      tag: 'Anti-Waste',
    ),
    HealthTip(
      title: 'Siapkan Air Minum Dekat Meja',
      subtitle: 'Menaruh gelas atau botol di dekat area belajar membantu mencatat minum lebih rutin.',
      icon: Icons.water_drop_outlined,
      tag: 'Hidrasi',
    ),
    HealthTip(
      title: 'Padukan Protein Nabati & Telur',
      subtitle: 'Tempe, tahu, dan telur mudah diolah serta ramah untuk estimasi anggaran harian.',
      icon: Icons.eco_outlined,
      tag: 'Hemat',
    ),
    HealthTip(
      title: 'Rencanakan Porsi Secukupnya',
      subtitle: 'Menyesuaikan jumlah porsi saat merencanakan menu membantu mengurangi sisa makanan.',
      icon: Icons.restaurant_menu_outlined,
      tag: 'Perencanaan',
    ),
  ];

  @override
  State<HealthTipCard> createState() => _HealthTipCardState();
}

class _HealthTipCardState extends State<HealthTipCard> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tips = widget.tips;
    if (tips.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final cardHeight = (156 * textScale.clamp(1.0, 2.0)).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppConstants.spaceSm,
          runSpacing: 4,
          children: [
            Text(
              'Tips Sehat & Hemat',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            if (widget.onTapTip != null)
              TextButton(
                onPressed: widget.onTapTip,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Lihat Insight'),
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceXs),
        SizedBox(
          height: cardHeight,
          child: PageView.builder(
            controller: _controller,
            itemCount: tips.length,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) {
              final tip = tips[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                elevation: 0,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withAlpha(60),
                  ),
                ),
                child: InkWell(
                  onTap: widget.onTapTip,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            tip.icon,
                            size: 18,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceSm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Wrap(
                                spacing: AppConstants.spaceXs,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    tip.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(
                                        AppConstants.radiusFull,
                                      ),
                                    ),
                                    child: Text(
                                      tip.tag,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tip.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (tips.length > 1) ...[
          const SizedBox(height: AppConstants.spaceSm),
          Center(
            child: PageDots(count: tips.length, currentIndex: _currentIndex),
          ),
        ],
      ],
    );
  }
}
