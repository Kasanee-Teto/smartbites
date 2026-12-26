// Owner: Louis | FR: FR-04, FR-05, FR-06, FR-32, FR-36, FR-40
// Arsitektur Beranda (urutan atas ke bawah):
// 1. Header tanggal & sapaan singkat (tanpa teks ganda "SmartBites" / "Beranda")
// 2. StreakCard ringkas di bagian atas (1 ikon api Material, tanpa emoji)
// 3. BudgetCard mingguan
// 4. Kartu ringkasan 1-ketukan: Air Minum & Sisa Makanan (rute terpisah)
// 5. Menu Hari Ini (slot mudah dipindai: nama, estimasi Rp, checkbox, Ganti)
// 6. Pakai Dulu (pantry priority) & Tips Hemat & Sehat (swipeable)

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:budget_bites/core/widgets/section_title.dart';
import 'package:budget_bites/features/home/widgets/health_tip_card.dart';
import 'package:budget_bites/features/insights/models/daily_log.dart';
import 'package:budget_bites/features/insights/widgets/streak_card.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/budget_card.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_priority_card.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.profile,
    this.userName = 'Rani',
    this.todayMeals = const [],
    this.todayEntries = const [],
    this.todayExternalMeals = const [],
    this.pantryItems = const [],
    this.restockSuggestions = const [],
    this.onAddRestockToGrocery,
    this.onDismissRestockSuggestions,
    this.totalWeeklyBudget = AppConstants.defaultWeeklyBudget,
    this.currentSpent = 0,
    this.weeklyExternalSpend = 0,
    this.weeklyGrocerySpend = 0,
    this.remainingDays = 3,
    this.todayWaterMl = 0,
    this.todayWasteCount = 0,
    this.monthlyWasteLoss = 0,
    this.noWasteMarkedToday = false,
    this.streakDays = 0,
    this.streakLevel = 1,
    this.streakNextTarget = 3,
    this.streakProgress = 0,
    this.isLoggedToday = true,
    this.isStreakBroken = false,
    this.streakFreezeActive = false,
    this.streakFreezeAvailable = false,
    this.today,
    this.now,
    this.onOpenAchievements,
    this.onOpenMealPlan,
    this.onOpenMealDetail,
    this.onToggleMealEaten,
    this.onSwapMeal,
    this.onDeleteExternalMeal,
    this.onOpenInsight,
    this.onOpenWater,
    this.onOpenFoodWaste,
    this.onOpenPantry,
    this.onOpenNotifications,
    this.onOpenProfile,
    super.key,
  });

  final UserProfile profile;
  final String userName;
  final List<Meal> todayMeals;
  final List<PlannedMeal> todayEntries;
  final List<ExternalMealLog> todayExternalMeals;
  final List<PantryItem> pantryItems;
  final List<PantryItem> restockSuggestions;
  final ValueChanged<List<PantryItem>>? onAddRestockToGrocery;
  final VoidCallback? onDismissRestockSuggestions;
  final int totalWeeklyBudget;
  final int currentSpent;
  final int weeklyExternalSpend;
  final int weeklyGrocerySpend;
  final int remainingDays;
  final int todayWaterMl;
  final int todayWasteCount;
  final int monthlyWasteLoss;
  final bool noWasteMarkedToday;
  final int streakDays;
  final int streakLevel;
  final int streakNextTarget;
  final int streakProgress;
  final bool isLoggedToday;
  final bool isStreakBroken;
  final bool streakFreezeActive;
  final bool streakFreezeAvailable;
  final DateTime? today;
  final DateTime? now;
  final VoidCallback? onOpenAchievements;
  final VoidCallback? onOpenMealPlan;
  final ValueChanged<Meal>? onOpenMealDetail;
  final void Function(PlannedMeal entry, {required bool eaten})?
  onToggleMealEaten;
  final ValueChanged<PlannedMeal>? onSwapMeal;
  final ValueChanged<String>? onDeleteExternalMeal;
  final VoidCallback? onOpenInsight;
  final VoidCallback? onOpenWater;
  final VoidCallback? onOpenFoodWaste;
  final VoidCallback? onOpenPantry;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenProfile;

  String get _displayName => userName.trim().isEmpty ? 'Rani' : userName.trim();

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final effectiveToday = today ?? now ?? DateTime.now();

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final windowSize = windowSizeFor(constraints.maxWidth);
            final compact = windowSize == WindowSize.compact;
            final expanded = windowSize == WindowSize.expanded;
            final gutter = compact ? 16.0 : 24.0;
            final maxWidth = expanded ? 1100.0 : 840.0;

            final streak = StreakCard(
              streak: streakDays,
              level: streakLevel,
              nextTarget: streakNextTarget,
              progress: streakProgress,
              isLoggedToday: isLoggedToday,
              isBroken: isStreakBroken,
              freezeActive: streakFreezeActive,
              freezeAvailable: streakFreezeAvailable,
              compact: true,
              onTap: onOpenAchievements,
            );

            final budget = BudgetCard(
              spent: currentSpent,
              budget: totalWeeklyBudget,
              remainingDays: remainingDays,
              externalSpend: weeklyExternalSpend,
              grocerySpend: weeklyGrocerySpend,
              onTap: onOpenInsight,
            );

            final quickMetrics = _buildQuickMetrics(context, colors);
            final menuToday = _buildTodayMenu(context, colors);
            final pantry = _buildPantrySection(colors, effectiveToday);
            final tips = _buildTipsSection();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(
                  context,
                  colors,
                  effectiveToday,
                  gutter,
                  compact: compact,
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: SingleChildScrollView(
                        key: const PageStorageKey('beranda-scroll'),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 112),
                          child: expanded
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          streak,
                                          const SizedBox(
                                            height: AppConstants.spaceMd,
                                          ),
                                          budget,
                                          const SizedBox(
                                            height: AppConstants.spaceMd,
                                          ),
                                          quickMetrics,
                                          const SizedBox(
                                            height: AppConstants.spaceLg,
                                          ),
                                          menuToday,
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppConstants.spaceLg),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          pantry,
                                          const SizedBox(
                                            height: AppConstants.spaceLg,
                                          ),
                                          tips,
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    streak,
                                    const SizedBox(
                                      height: AppConstants.spaceMd,
                                    ),
                                    budget,
                                    const SizedBox(
                                      height: AppConstants.spaceMd,
                                    ),
                                    quickMetrics,
                                    const SizedBox(
                                      height: AppConstants.spaceLg,
                                    ),
                                    menuToday,
                                    const SizedBox(
                                      height: AppConstants.spaceLg,
                                    ),
                                    pantry,
                                    const SizedBox(
                                      height: AppConstants.spaceLg,
                                    ),
                                    tips,
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    EditorialTheme colors,
    DateTime effectiveToday,
    double gutter, {
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateLabel = indonesianDayDate(effectiveToday);
    return Container(
      padding: EdgeInsets.fromLTRB(
        gutter,
        10,
        compact ? AppConstants.spaceSm : gutter,
        10,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant.withAlpha(50)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dateLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppConstants.spaceXs - 2),
                Semantics(
                  header: true,
                  child: Text(
                    'Halo, $_displayName!',
                    style: colors.heading(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.spaceSm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onOpenNotifications != null)
                IconButton(
                  tooltip: 'Pengingat hidrasi',
                  icon: const Icon(Icons.notifications_outlined),
                  color: colorScheme.onSurfaceVariant,
                  onPressed: onOpenNotifications,
                ),
              if (onOpenProfile != null)
                Tooltip(
                  message: 'Buka profil',
                  child: InkWell(
                    onTap: onOpenProfile,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusFull,
                    ),
                    child: SizedBox.square(
                      dimension: AppConstants.minTouchTarget,
                      child: Center(
                        child: ProfileAvatar(
                          assetPath: profile.avatarAsset,
                          name: _displayName,
                          diameter: 28,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMetrics(BuildContext context, EditorialTheme colors) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final numberFormat = NumberFormat.decimalPattern('id');
    final targetMl = profile.waterTargetMl;
    final safeWater = todayWaterMl < 0 ? 0 : todayWaterMl;
    final waterProgress = targetMl > 0
        ? (safeWater / targetMl).clamp(0.0, 1.0)
        : 0.0;
    final waterValue = targetMl > 0
        ? '${numberFormat.format(safeWater)} / ${numberFormat.format(targetMl)} ml'
        : '${numberFormat.format(safeWater)} ml';

    final String wasteValue;
    final String wasteStatusLabel;
    final IconData wasteIcon;
    if (todayWasteCount > 0) {
      wasteValue = '$todayWasteCount catatan';
      wasteStatusLabel = 'Bulan ini: ${formatRupiah(monthlyWasteLoss)}';
      wasteIcon = Icons.delete_outline_rounded;
    } else if (noWasteMarkedToday) {
      wasteValue = 'Nihil sisa';
      wasteStatusLabel = 'Bulan ini: ${formatRupiah(monthlyWasteLoss)}';
      wasteIcon = Icons.eco_outlined;
    } else {
      wasteValue = 'Belum dicatat';
      wasteStatusLabel = 'Bulan ini: ${formatRupiah(monthlyWasteLoss)}';
      wasteIcon = Icons.delete_outline_rounded;
    }

    final waterCard = _CompactRouteCard(
      icon: Icons.water_drop_rounded,
      title: 'Air Minum',
      value: waterValue,
      subtitle: targetMl > 0
          ? '${(waterProgress * 100).round()}% target harian'
          : 'Target belum diatur',
      progress: waterProgress,
      background: colors.water,
      foreground: colors.blue,
      semanticLabel:
          'Air minum hari ini $waterValue. Ketuk untuk membuka pelacak air.',
      onTap: onOpenWater,
    );

    final wasteCard = _CompactRouteCard(
      icon: wasteIcon,
      title: 'Sisa Makanan',
      value: wasteValue,
      subtitle: wasteStatusLabel,
      background: colors.dark
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : const Color(0xFFFDF1E8),
      foreground: colors.dark
          ? const Color(0xFFFFB786)
          : const Color(0xFF964900),
      semanticLabel:
          'Sisa makanan hari ini: $wasteValue. $wasteStatusLabel. '
          'Ketuk untuk membuka catatan sisa makanan.',
      onTap: onOpenFoodWaste,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackVertically = constraints.maxWidth < 340 || textScale >= 1.6;
        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              waterCard,
              const SizedBox(height: AppConstants.spaceSm + 4),
              wasteCard,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: waterCard),
              const SizedBox(width: AppConstants.spaceSm + 4),
              Expanded(child: wasteCard),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTodayMenu(BuildContext context, EditorialTheme colors) {
    final theme = Theme.of(context);
    final mealMap = {for (final meal in todayMeals) meal.id: meal};
    final swapBySlotId = {
      for (final log in todayExternalMeals)
        if (log.replacedPlannedMealId != null) log.replacedPlannedMealId!: log,
    };
    final extraExternal = todayExternalMeals
        .where((log) => log.replacedPlannedMealId == null)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: 'Menu Hari Ini',
          trailing: onOpenMealPlan == null
              ? null
              : TextButton(
                  onPressed: onOpenMealPlan,
                  child: const Text('Lihat rencana'),
                ),
        ),
        const SizedBox(height: AppConstants.spaceXs),
        if (todayEntries.isEmpty)
          Card(
            elevation: 0,
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              side: BorderSide(color: colors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.restaurant_menu_outlined, color: colors.muted),
                      const SizedBox(width: AppConstants.spaceSm + 2),
                      Expanded(
                        child: Text(
                          'Belum ada menu terjadwal hari ini',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (onOpenMealPlan != null) ...[
                    const SizedBox(height: AppConstants.spaceSm),
                    OutlinedButton(
                      onPressed: onOpenMealPlan,
                      child: const Text('Rencanakan menu'),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          for (final entry in todayEntries)
            if (mealMap[entry.mealId] case final Meal meal)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TodayMealSlotTile(
                  entry: entry,
                  meal: meal,
                  swappedWith: swapBySlotId[entry.id],
                  onOpenDetail: onOpenMealDetail == null
                      ? null
                      : () => onOpenMealDetail!(meal),
                  onToggleEaten: onToggleMealEaten == null
                      ? null
                      : (checked) => onToggleMealEaten!(entry, eaten: checked),
                  onSwap: onSwapMeal == null ? null : () => onSwapMeal!(entry),
                ),
              ),
        if (extraExternal.isNotEmpty) ...[
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            'Jajan / Makan di Luar Hari Ini',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          for (final item in extraExternal)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                elevation: 0,
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  side: BorderSide(color: colors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 20,
                        color: colors.green,
                      ),
                      const SizedBox(width: AppConstants.spaceSm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colors.ink,
                              ),
                            ),
                            Text(
                              formatRupiah(item.cost),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.muted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onDeleteExternalMeal != null)
                        IconButton(
                          tooltip: 'Hapus catatan ${item.name}',
                          onPressed: () => onDeleteExternalMeal!(item.id),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: colors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildPantrySection(EditorialTheme colors, DateTime effectiveToday) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(title: 'Prioritas pantry'),
          if (restockSuggestions.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceXs),
            _RestockSuggestionBanner(
              items: restockSuggestions,
              onAddToGrocery: onAddRestockToGrocery == null
                  ? null
                  : () => onAddRestockToGrocery!(restockSuggestions),
              onDismiss: onDismissRestockSuggestions,
            ),
            const SizedBox(height: AppConstants.spaceSm + 2),
          ] else
            const SizedBox(height: AppConstants.spaceXs),
          PantryPriorityCard(
            items: pantryItems,
            today: effectiveToday,
            onOpenPantry: onOpenPantry,
          ),
        ],
      );

  Widget _buildTipsSection() => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(title: 'Tips Hemat & Sehat'),
      SizedBox(height: AppConstants.spaceXs),
      HealthTipCard(),
    ],
  );
}

class _CompactRouteCard extends StatelessWidget {
  const _CompactRouteCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.background,
    required this.foreground,
    required this.semanticLabel,
    this.progress,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final double? progress;
  final Color background;
  final Color foreground;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: semanticLabel,
      button: onTap != null,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppConstants.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: foreground, size: 20),
                      const SizedBox(width: AppConstants.spaceXs + 2),
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: foreground,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm + 2),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: AppConstants.spaceSm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusFull,
                      ),
                      child: LinearProgressIndicator(
                        value: progress!.clamp(0.0, 1.0),
                        minHeight: 6,
                        color: foreground,
                        backgroundColor: foreground.withAlpha(45),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppConstants.spaceXs + 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
}

class _RestockSuggestionBanner extends StatelessWidget {
  const _RestockSuggestionBanner({
    required this.items,
    this.onAddToGrocery,
    this.onDismiss,
  });

  final List<PantryItem> items;
  final VoidCallback? onAddToGrocery;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final names = items.map((e) => e.name).join(', ');
    return Card(
      elevation: 0,
      color: colors.secondaryFixed.withAlpha(120),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(color: colors.outlineVariant.withAlpha(100)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 20,
                  color: colors.onSecondaryFixed,
                ),
                const SizedBox(width: AppConstants.spaceSm + 2),
                Expanded(
                  child: Text(
                    'Stok menipis setelah memasak: $names',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSecondaryFixed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm + 2),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (onAddToGrocery != null)
                  FilledButton.tonal(
                    onPressed: onAddToGrocery,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(
                        AppConstants.minTouchTarget,
                        AppConstants.minTouchTarget,
                      ),
                    ),
                    child: const Text('Tambah ke Belanja'),
                  ),
                if (onDismiss != null)
                  TextButton(
                    onPressed: onDismiss,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        AppConstants.minTouchTarget,
                        AppConstants.minTouchTarget,
                      ),
                    ),
                    child: const Text('Abaikan'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayMealSlotTile extends StatelessWidget {
  const _TodayMealSlotTile({
    required this.entry,
    required this.meal,
    this.swappedWith,
    this.onOpenDetail,
    this.onToggleEaten,
    this.onSwap,
  });

  final PlannedMeal entry;
  final Meal meal;
  final ExternalMealLog? swappedWith;
  final VoidCallback? onOpenDetail;
  final ValueChanged<bool>? onToggleEaten;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final editorial = EditorialTheme.of(context);
    final time =
        '${entry.scheduledAt.hour.toString().padLeft(2, '0')}:'
        '${entry.scheduledAt.minute.toString().padLeft(2, '0')}';
    final estCost = (meal.price * entry.servings).round();
    final isSwapped = swappedWith != null;

    return Card(
      elevation: 0,
      color: editorial.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(color: editorial.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetail,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 10, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppConstants.minTouchTarget,
                height: AppConstants.minTouchTarget,
                child: Checkbox(
                  value: entry.isEaten,
                  onChanged: onToggleEaten == null
                      ? null
                      : (value) => onToggleEaten!(value ?? false),
                  semanticLabel: 'Tandai ${meal.name} sudah dimakan',
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '$time · ${meal.category}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: editorial.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (entry.isEaten)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryFixed,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusFull,
                              ),
                            ),
                            child: Text(
                              'Dimakan',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: colors.onPrimaryFixed,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceXs - 1),
                    Text(
                      meal.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: editorial.ink,
                        decoration: entry.isEaten || isSwapped
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceXs - 2),
                    Text(
                      'Est. ${formatRupiah(estCost)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: editorial.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (isSwapped) ...[
                      const SizedBox(height: AppConstants.spaceXs + 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryFixed.withAlpha(140),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusFull,
                          ),
                        ),
                        child: Text(
                          'Diganti: ${swappedWith!.name} '
                          '(${formatRupiah(swappedWith!.cost)})',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSecondaryFixed,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onSwap != null)
                TextButton.icon(
                  onPressed: onSwap,
                  style: TextButton.styleFrom(
                    foregroundColor: editorial.muted,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(
                      AppConstants.minTouchTarget,
                      AppConstants.minTouchTarget,
                    ),
                  ),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: const Text('Ganti'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
