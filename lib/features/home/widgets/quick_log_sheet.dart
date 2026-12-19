// Owner: Louis | FR: FR-30, FR-31, FR-35 (hooks: FR-32, FR-33, FR-34)
// Design references:
// - stitch_smartbites_meal_budget_planner/smartbites_modal_catat_cepat_1/code.html
// - stitch_smartbites_meal_budget_planner/smartbites_modal_catat_cepat_2/code.html

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';

/// Modal Bottom Sheet interaktif "Catat Cepat" untuk mencatat asupan air minum,
/// menandai menu makanan yang selesai disantap, serta mencatat makanan terbuang
/// secara kilat dalam maksimal 2 ketukan (PRD T5, T6, FR-30..35).
class QuickLogSheet extends StatefulWidget {
  const QuickLogSheet({
    required this.dailyWaterTargetMl,
    required this.currentWaterMl,
    required this.todayPlannedMeals,
    required this.mealCatalog,
    required this.onLogWater,
    required this.onMarkMealEaten,
    required this.onLogWaste,
    required this.onNoWaste,
    super.key,
    this.initialTab = 0,
    this.lastWaterMl = 250,
    this.pantryItems = const [],
    this.onOpenWasteForm,
    this.pantryEntries = const [],
    this.onClose,
  });

  final int dailyWaterTargetMl;
  final int currentWaterMl;
  final int initialTab;
  final int lastWaterMl;
  final List<PlannedMeal> todayPlannedMeals;
  final List<Meal> mealCatalog;
  final List<PantryItem> pantryItems;
  final List<({String name, int basePrice})> pantryEntries;
  final ValueChanged<int> onLogWater;
  final ValueChanged<PlannedMeal> onMarkMealEaten;
  final void Function(String itemName, String portion, int estimatedLoss)
  onLogWaste;
  final VoidCallback onNoWaste;
  final VoidCallback? onOpenWasteForm;
  final VoidCallback? onClose;

  @override
  State<QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends State<QuickLogSheet> {
  late int _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 20),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                  ),
                  _buildHeader(context, theme, colorScheme),
                  const SizedBox(height: 20),
                  _buildTabSwitcher(context, theme, colorScheme),
                  const SizedBox(height: 20),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.zero,
                      physics: const ClampingScrollPhysics(),
                      child: switch (_selectedTab) {
                        0 => _buildWaterPane(context, theme, colorScheme),
                        1 => _buildMealPane(context, theme, colorScheme),
                        _ => _buildWastePane(context, theme, colorScheme),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER & TAB CONTROLS
  // ---------------------------------------------------------------------------

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Icons.bolt_rounded, color: colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catat Cepat',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Catat aktivitas harian dalam 2 ketukan',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
          tooltip: 'Tutup',
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }

  Widget _buildTabSwitcher(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              index: 0,
              icon: Icons.water_drop_outlined,
              label: 'Minum',
              theme: theme,
              colorScheme: colorScheme,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildTabButton(
              index: 1,
              icon: Icons.restaurant_rounded,
              label: 'Makan',
              theme: theme,
              colorScheme: colorScheme,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildTabButton(
              index: 2,
              icon: Icons.delete_outline_rounded,
              label: 'Food Waste',
              theme: theme,
              colorScheme: colorScheme,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required int index,
    required IconData icon,
    required String label,
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    final isSelected = _selectedTab == index;

    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? colorScheme.onPrimary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: MINUM (WATER LOGGING)
  // ---------------------------------------------------------------------------

  Widget _buildWaterPane(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final target = widget.dailyWaterTargetMl > 0
        ? widget.dailyWaterTargetMl
        : 2000;
    final progress = (widget.currentWaterMl / target).clamp(0.0, 1.0);
    final percent = (widget.currentWaterMl / target * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hidrasi hari ini',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${widget.currentWaterMl}',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.primary,
                                ),
                              ),
                              TextSpan(
                                text: ' / $target ml',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.water_drop_rounded,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: colorScheme.primary,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$percent% dari target harian',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Pilih jumlah minum',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        _buildWaterOptionCard(
          context,
          theme,
          colorScheme,
          amount: 150,
          label: '+150 ml',
          subtitle: 'Cangkir / Kopi pagi',
          icon: Icons.coffee_rounded,
          isLastUsed: widget.lastWaterMl == 150,
        ),
        _buildWaterOptionCard(
          context,
          theme,
          colorScheme,
          amount: 250,
          label: '+250 ml',
          subtitle: 'Gelas minum',
          icon: Icons.local_drink_outlined,
          isLastUsed: widget.lastWaterMl == 250,
        ),
        _buildWaterOptionCard(
          context,
          theme,
          colorScheme,
          amount: 500,
          label: '+500 ml',
          subtitle: 'Botol / Tumbler',
          icon: Icons.water_drop_outlined,
          isLastUsed: widget.lastWaterMl == 500,
        ),
      ],
    );
  }

  Widget _buildWaterOptionCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme, {
    required int amount,
    required String label,
    required String subtitle,
    required IconData icon,
    required bool isLastUsed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => widget.onLogWater(amount),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: colorScheme.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (isLastUsed)
                          Text(
                            'Terakhir',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: colorScheme.onPrimary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: MAKAN (MEAL LOGGING - FR-32)
  // ---------------------------------------------------------------------------

  Widget _summaryCard(
    ThemeData theme,
    ColorScheme colors, {
    required String title,
    required String value,
    required String detail,
    required IconData icon,
    String suffix = '',
    double? progress,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: value,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                            ),
                          ),
                          TextSpan(
                            text: suffix,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: colors.primary),
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: colors.primary,
                backgroundColor: colors.surfaceContainerHighest,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            detail,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityIcon(ColorScheme colors, IconData icon) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Icon(icon, color: colors.primary, size: 24),
  );

  Widget _sectionTitle(ThemeData theme, String title) => Text(
    title,
    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
  );

  Widget _buildMealPane(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final entries = <({PlannedMeal plan, Meal? meal, int index})>[
      for (var i = 0; i < widget.todayPlannedMeals.length; i++)
        (
          plan: widget.todayPlannedMeals[i],
          meal: widget.mealCatalog
              .where((m) => m.id == widget.todayPlannedMeals[i].mealId)
              .firstOrNull,
          index: i,
        ),
    ];
    final total = entries.length;
    final completed = entries.where((e) => e.plan.isEaten).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summaryCard(
          theme,
          colors,
          title: 'Makan hari ini',
          value: '$completed',
          suffix: ' / $total menu',
          icon: Icons.restaurant_rounded,
          progress: total == 0 ? 0.0 : completed / total,
          detail: total == 0
              ? 'Belum ada jadwal makan'
              : '${(completed / total * 100).round()}% menu selesai',
        ),
        const SizedBox(height: 20),
        _sectionTitle(theme, 'Jadwal makan hari ini'),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Text(
            'Rencanakan menu harian di tab Menu & Gizi',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: AssetImageWithFallback(
                    assetPath: entry.meal!.imageAsset,
                    width: 72,
                    height: 72,
                    borderRadius: BorderRadius.circular(12),
                    fallbackIcon: Icons.restaurant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (entry.index) {
                          0 => 'Sarapan',
                          1 => 'Makan Siang',
                          2 => 'Makan Malam',
                          _ => 'Menu ${entry.index + 1}',
                        },
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.meal?.name ?? 'Menu tidak tersedia',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (entry.meal != null)
                        Text(
                          '${formatRupiah(entry.meal!.price)} • ${entry.meal!.calories} kkal',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      if (entry.plan.isEaten)
                        Text(
                          'Tercatat',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 15),
                if (!entry.plan.isEaten)
                  IconButton.filled(
                    tooltip: 'Tandai selesai',
                    onPressed: () => widget.onMarkMealEaten(entry.plan),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      minimumSize: const Size(44, 44),
                    ),
                    icon: const Icon(Icons.done_rounded, size: 20),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildWastePane(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _summaryCard(
          theme,
          colors,
          title: 'Food waste hari ini',
          value: '${widget.pantryEntries.length}',
          suffix: ' bahan siap dicatat',
          detail: 'Catat sisa makanan atau hari tanpa sisa',
          icon: Icons.eco_outlined,
        ),
        const SizedBox(height: 20),
        _sectionTitle(theme, 'Catat aktivitas'),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              _activityIcon(colors, Icons.eco_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tanpa sisa makanan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Catat hari ini tanpa makanan terbuang',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Catat tanpa sisa',
                onPressed: widget.onNoWaste,
                style: IconButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  minimumSize: const Size(44, 44),
                ),
                icon: const Icon(Icons.done_rounded, size: 20),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionTitle(theme, 'Catat sisa bahan pantry'),
        const SizedBox(height: 8),
        if (widget.pantryEntries.isEmpty)
          Text(
            widget.pantryItems.isEmpty
                ? 'Belum ada bahan di pantry.'
                : 'Data bahan belum tersedia untuk catat cepat',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        for (final item in widget.pantryEntries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _activityIcon(colors, Icons.inventory_2_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            item.basePrice > 0
                                ? formatRupiah(item.basePrice)
                                : 'Harga belum tersedia',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final portion in [
                      (label: 'Sedikit', fraction: .25),
                      (label: 'Setengah', fraction: .5),
                      (label: 'Semua', fraction: 1.0),
                    ])
                      FilledButton.tonal(
                        onPressed: () => widget.onLogWaste(
                          item.name,
                          portion.label,
                          (item.basePrice * portion.fraction).round(),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.surfaceContainerHighest,
                          foregroundColor: colors.onSurface,
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Text(portion.label),
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (widget.onOpenWasteForm != null)
          Align(
            child: TextButton.icon(
              onPressed: widget.onOpenWasteForm,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Catat lainnya'),
            ),
          ),
      ],
    );
  }
}

Future<void> showQuickLogSheet(
  BuildContext context, {
  required int dailyWaterTargetMl,
  required int currentWaterMl,
  required List<PlannedMeal> todayPlannedMeals,
  required List<Meal> mealCatalog,
  required ValueChanged<int> onLogWater,
  required ValueChanged<PlannedMeal> onMarkMealEaten,
  required void Function(String itemName, String portion, int estimatedLoss)
  onLogWaste,
  required VoidCallback onNoWaste,
  int initialTab = 0,
  int lastWaterMl = 250,
  List<PantryItem> pantryItems = const [],
  List<({String name, int basePrice})> pantryEntries = const [],
  VoidCallback? onOpenWasteForm,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (modalContext) => QuickLogSheet(
      dailyWaterTargetMl: dailyWaterTargetMl,
      currentWaterMl: currentWaterMl,
      initialTab: initialTab,
      lastWaterMl: lastWaterMl,
      todayPlannedMeals: todayPlannedMeals,
      mealCatalog: mealCatalog,
      pantryItems: pantryItems,
      pantryEntries: pantryEntries,
      onLogWater: (amount) {
        Navigator.of(modalContext).pop();
        onLogWater(amount);
      },
      onMarkMealEaten: (meal) {
        Navigator.of(modalContext).pop();
        onMarkMealEaten(meal);
      },
      onLogWaste: (item, portion, loss) {
        Navigator.of(modalContext).pop();
        onLogWaste(item, portion, loss);
      },
      onNoWaste: () {
        Navigator.of(modalContext).pop();
        onNoWaste();
      },
      onOpenWasteForm: onOpenWasteForm == null
          ? null
          : () {
              Navigator.of(modalContext).pop();
              onOpenWasteForm.call();
            },
      onClose: () => Navigator.of(modalContext).pop(),
    ),
  );
}
