// Owner: Louis | FR: FR-06
// Kartu tips hemat & sehat ramah budget anak kos (tanpa klaim medis/gym/ahli gizi).

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/widgets/page_dots.dart';
import 'package:flutter/material.dart';

class _HealthTipItem {
  const _HealthTipItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

const List<_HealthTipItem> _tips = [
  _HealthTipItem(
    icon: Icons.kitchen_outlined,
    title: 'Masak dari Stok Kos',
    description:
        'Utamakan bahan yang paling dekat tanggal kedaluwarsanya agar belanjaan '
        'tidak terbuang sia-sia.',
  ),
  _HealthTipItem(
    icon: Icons.swap_horiz_rounded,
    title: 'Mode Fleksibel Tukar Makan',
    description:
        'Sempat jajan atau makan di luar? Catat nominalnya agar sisa budget '
        'minggu ini tetap akurat.',
  ),
  _HealthTipItem(
    icon: Icons.savings_outlined,
    title: 'Pantau Rupiah Terbuang',
    description:
        'Mencatat sisa makanan membantumu melihat kebocoran uang makan '
        'bulanan dan mengurangi bahan basi.',
  ),
];

/// Kartu tips hemat & sehat yang dapat digeser (swipe) atau diketuk melalui
/// indikator halaman. Tinggi menyesuaikan isi sehingga aman pada text scale 2.0.
class HealthTipCard extends StatefulWidget {
  const HealthTipCard({super.key});

  @override
  State<HealthTipCard> createState() => _HealthTipCardState();
}

class _HealthTipCardState extends State<HealthTipCard> {
  int _index = 0;

  void _goTo(int next) {
    final normalized = (next + _tips.length) % _tips.length;
    if (normalized == _index) return;
    setState(() => _index = normalized);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tip = _tips[_index];

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -120) {
          _goTo(_index + 1);
        } else if (velocity > 120) {
          _goTo(_index - 1);
        }
      },
      child: Card(
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          side: BorderSide(color: colors.outlineVariant.withAlpha(80)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                    ),
                    child: Icon(tip.icon, color: colors.primary, size: 22),
                  ),
                  const SizedBox(width: AppConstants.spaceSm + 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tip.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(
                          tip.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Tips sebelumnya',
                    onPressed: () => _goTo(_index - 1),
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: colors.onSurfaceVariant,
                  ),
                  Flexible(
                    child: PageDots(
                      count: _tips.length,
                      currentIndex: _index,
                      onDotTapped: _goTo,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tips berikutnya',
                    onPressed: () => _goTo(_index + 1),
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
