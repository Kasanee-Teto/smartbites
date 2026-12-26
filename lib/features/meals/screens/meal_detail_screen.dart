// Owner: Jessica | Recipe, allergy information, and nutrition amounts.
import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/widgets/nutrition_summary.dart';
import 'package:flutter/material.dart';

class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({
    required this.meal,
    this.userAllergies = const [],
    this.onAddToGrocery,
    this.onPlan,
    this.onBack,
    this.initialServings = 1,
    this.actions = const [],
    super.key,
  });
  final Meal meal;
  final List<String> userAllergies;
  final void Function(Meal meal, double servings)? onAddToGrocery;
  final void Function(Meal meal, double servings)? onPlan;
  final VoidCallback? onBack;
  final double initialServings;
  final List<Widget> actions;
  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  late double _servings = widget.initialServings.isFinite
      ? widget.initialServings.clamp(
          AppConstants.mealDetailServingStep,
          AppConstants.maxMealServings,
        )
      : 1;
  int _recipeTab = 0;
  ThemeData get theme => Theme.of(context);
  ColorScheme get c => theme.colorScheme;
  Meal get meal => widget.meal;
  bool get canCook => meal.source == MealSource.cook;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: c.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(
          'Detail menu',
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: c.onSurface,
          ),
        ),
        scrolledUnderElevation: 0,
        elevation: 0,
        backgroundColor: c.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        actions: widget.actions,
        leading: BackButton(
          onPressed: widget.onBack ?? () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AssetImageWithFallback(
                    assetPath: meal.imageAsset,
                    height: 280,
                    width: double.infinity,
                    fallbackIcon: Icons.restaurant,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 240),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.light
                            ? Colors.white
                            : c.surfaceContainerLowest,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(36),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _header(),
                          const SizedBox(height: 20),
                          _allergyInfo(),
                          const SizedBox(height: 20),
                          _portionSelector(),
                          const SizedBox(height: AppConstants.spaceLg),
                          _nutrition(),
                          const SizedBox(height: AppConstants.spaceLg),
                          if (canCook) _recipe() else _purchaseNote(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.onPlan == null
          ? null
          : SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: c.onPrimary,
                        minimumSize: const Size.fromHeight(52),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => widget.onPlan!(meal, _servings),
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: 20,
                      ),
                      label: const Text('Masukkan rencana'),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: c.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(30),
            ),
            child: _meta(
              Icons.restaurant_outlined,
              meal.source.label,
              accent: true,
            ),
          ),
          if (meal.diet != null)
            _meta(Icons.eco_outlined, meal.diet!.label, accent: true),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        meal.name,
        style: theme.textTheme.headlineMedium?.copyWith(
          fontSize: 28,
          height: 1.18,
          color: c.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          if (canCook)
            _meta(Icons.timer_outlined, '${meal.cookTimeMinutes} menit'),
          _meta(Icons.schedule_outlined, meal.category),
        ],
      ),
    ],
  );

  Widget _meta(IconData icon, String label, {bool accent = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: accent ? c.primary : c.onSurfaceVariant),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: accent ? c.primary : c.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ],
  );

  Widget _allergyInfo() {
    final warning = matchesAllergy(meal, widget.userAllergies);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warning ? c.errorContainer : c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: warning
                  ? c.onErrorContainer.withAlpha(18)
                  : c.primary.withAlpha(18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              warning ? Icons.warning_amber_rounded : Icons.info_outline,
              size: 21,
              color: warning ? c.onErrorContainer : c.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi alergen',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: warning ? c.onErrorContainer : c.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceXs),
                Text(
                  meal.allergens.isEmpty
                      ? 'Tidak ada alergen tercatat'
                      : meal.allergens.join(', '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: warning ? c.onErrorContainer : c.onSurface,
                  ),
                ),
                if (warning)
                  Text(
                    'Perhatian: terdapat alergen yang cocok dengan profil Anda',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.onErrorContainer,
                    ),
                  ),
                const SizedBox(height: AppConstants.spaceXs),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _portionSelector() {
    final description = Text(
      'Takaran dasar: ${meal.nutrition.servingSize} (${nutrientNumber(meal.nutrition.servingSizeGrams)} g)',
      style: theme.textTheme.bodySmall?.copyWith(
        color: c.onSurfaceVariant,
        height: 1.4,
      ),
    );
    final heading = Text(
      'Jumlah porsi',
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    final controls = Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _portionButton(false),
          SizedBox(
            width: 40,
            child: Text(
              nutrientNumber(_servings),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: c.onSurface,
              ),
            ),
          ),
          _portionButton(true),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: AppConstants.spaceXs),
            description,
          ],
        );
        if (constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(14) > 19) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [details, const SizedBox(height: AppConstants.spaceSm + 4), controls],
          );
        }
        return Row(
          children: [
            Expanded(child: details),
            const SizedBox(width: AppConstants.spaceSm + 4),
            controls,
          ],
        );
      },
    );
  }

  Widget _portionButton(bool add) => IconButton(
    tooltip: add ? 'Tambah porsi' : 'Kurangi porsi',
    onPressed:
        (add
            ? _servings >= AppConstants.maxMealServings
            : _servings <= AppConstants.mealDetailServingStep)
        ? null
        : () => setState(() {
            _servings =
                (_servings +
                        (add
                            ? AppConstants.mealDetailServingStep
                            : -AppConstants.mealDetailServingStep))
                    .clamp(
                      AppConstants.mealDetailServingStep,
                      AppConstants.maxMealServings,
                    );
          }),
    color: c.primary,
    icon: Icon(add ? Icons.add_rounded : Icons.remove_rounded, size: 20),
  );

  Widget _nutrition() => NutritionSummary(
    entries: [
      PlannedMeal(
        id: 'detail',
        mealId: meal.id,
        scheduledAt: DateTime(2000),
        servings: _servings,
      ),
    ],
    meals: [meal],
    goals: const {},
    allNutrients: true,
    mode: NutritionSummaryMode.mealDetail,
  );

  Widget _recipe() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(AppConstants.spaceXs),
        decoration: BoxDecoration(
          color: c.surfaceContainerLow,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: c.outlineVariant),
        ),
        child: Row(
          children: [
            Expanded(child: _tab(0, 'Bahan resep')),
            const SizedBox(width: AppConstants.spaceXs),
            Expanded(child: _tab(1, 'Cara memasak')),
          ],
        ),
      ),
      const SizedBox(height: AppConstants.spaceMd + 4),
      if (_recipeTab == 0) _ingredients() else _instructions(),
    ],
  );

  Widget _tab(int index, String label) {
    final selected = _recipeTab == index;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppConstants.radiusXl),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusXl),
          onTap: () => setState(() => _recipeTab = index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected ? c.onPrimary : c.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ingredients() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Bahan resep',
        style: theme.textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: c.onSurface,
        ),
      ),
      const SizedBox(height: AppConstants.spaceXs),
      Text(
        '${meal.ingredients.length} bahan',
        style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
      ),
      const SizedBox(height: AppConstants.spaceSm + 4),
      if (meal.ingredients.isEmpty) const Text('Bahan resep belum tersedia'),
      for (final item in meal.ingredients)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _tileIcon(Icons.shopping_basket_outlined),
                const SizedBox(width: AppConstants.spaceSm + 4),
                Expanded(
                  child: Text(
                    item,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: c.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (widget.onAddToGrocery != null && meal.ingredients.isNotEmpty) ...[
        const SizedBox(height: AppConstants.spaceSm),
        OutlinedButton.icon(
          onPressed: () => widget.onAddToGrocery!(meal, _servings),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.primary,
            side: BorderSide(color: c.outline),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          icon: const Icon(Icons.shopping_bag_outlined, size: 20),
          label: const Text('Tambah bahan ke belanja'),
        ),
      ],
    ],
  );

  Widget _tileIcon(IconData icon) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: c.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, color: c.primary, size: 19),
  );

  Widget _instructions() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Cara memasak',
        style: theme.textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: c.onSurface,
        ),
      ),
      const SizedBox(height: AppConstants.spaceMd),
      if (meal.steps.isEmpty) const Text('Cara memasak belum tersedia'),
      for (var i = 0; i < meal.steps.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${i + 1}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm + 2),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    meal.steps[i],
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      height: 1.5,
                      color: c.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _purchaseNote() => Container(
    padding: const EdgeInsets.all(AppConstants.spaceMd),
    decoration: BoxDecoration(
      color: c.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Beli siap makan', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppConstants.spaceXs + 2),
        const Text('Tidak ada daftar bahan dan resep pada makanan siap saji'),
      ],
    ),
  );
}
