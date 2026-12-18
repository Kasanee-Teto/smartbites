import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/summary_metric_card.dart';
import 'package:flutter/material.dart';

class BudgetOverviewCard extends StatelessWidget {
  const BudgetOverviewCard({
    required this.budget,
    required this.plannedCost,
    this.onTap,
    super.key,
  });

  final int budget;
  final int plannedCost;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final spent = plannedCost < 0 ? 0 : plannedCost;
    final ratio = budget > 0 ? spent / budget : 0.0;
    final difference = budget - spent;
    final value = budget <= 0 ? 'Belum diatur' : formatRupiah(difference.abs());
    return SummaryMetricCard(
      label: 'Minggu ini',
      value: value,
      caption: '${(ratio * 100).round()}% terpakai',
      progress: ratio,
      icon: Icons.account_balance_wallet_outlined,
      background: colors.sage,
      foreground: colors.green,
      semanticLabel:
          'Estimasi rencana ${formatRupiah(spent)} dari ${formatRupiah(budget)}. ${(ratio * 100).round()} persen terpakai',
      onTap: onTap,
    );
  }
}
