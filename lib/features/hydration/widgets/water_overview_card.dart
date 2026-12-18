import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/widgets/summary_metric_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class WaterOverviewCard extends StatelessWidget {
  const WaterOverviewCard({
    required this.currentMl,
    required this.targetMl,
    this.onTap,
    super.key,
  });

  final int currentMl;
  final int targetMl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final current = currentMl < 0 ? 0 : currentMl;
    final ratio = targetMl > 0 ? current / targetMl : 0.0;
    final number = NumberFormat.decimalPattern('id');
    final value = targetMl > 0
        ? '${number.format(current)} / ${number.format(targetMl)} ml'
        : '${number.format(current)} ml';
    return SummaryMetricCard(
      label: 'Hari ini',
      value: value,
      caption: targetMl > 0
          ? '${(ratio * 100).round()}% tercapai'
          : 'Target belum diatur',
      progress: ratio,
      icon: Icons.water_drop_outlined,
      background: colors.water,
      foreground: colors.blue,
      semanticLabel: 'Konsumsi air putih hari ini $value',
      onTap: onTap,
    );
  }
}
