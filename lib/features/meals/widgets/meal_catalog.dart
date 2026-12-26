// Owner: Jessica | Search and compare local meal options.
import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:flutter/material.dart';

class MealCatalog extends StatefulWidget {
  const MealCatalog({
    required this.meals,
    required this.allergies,
    required this.focus,
    required this.onSelect,
    required this.onDetail,
    this.preferences = const MealPreferences(),
    super.key,
  });
  final List<Meal> meals;
  final List<String> allergies;
  final NutritionFocus focus;
  final MealPreferences preferences;
  final ValueChanged<Meal> onSelect;
  final ValueChanged<Meal> onDetail;
  @override
  State<MealCatalog> createState() => _MealCatalogState();
}

class _MealCatalogState extends State<MealCatalog> {
  final _search = TextEditingController();
  MealSource? _source;
  String? _category;
  int _visible = 12;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _search.clear();
    _source = null;
    _category = null;
    _visible = 12;
  });

  Widget _chip(
    String label,
    bool selected,
    VoidCallback onTap, {
    bool outlined = false,
  }) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? (outlined ? c.surfaceContainerHigh : c.primary)
            : (outlined ? c.surfaceContainerLowest : c.surfaceContainerLow),
        shape: StadiumBorder(
          side: outlined
              ? BorderSide(color: selected ? c.primary : c.outlineVariant)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: t.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? (outlined ? c.primary : c.onPrimary)
                        : c.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _image(Meal meal, double width, double height) => ExcludeSemantics(
    child: AssetImageWithFallback(
      assetPath: meal.imageAsset,
      width: width,
      height: height,
      fallbackIcon: Icons.restaurant,
      borderRadius: BorderRadius.circular(14),
    ),
  );

  String _meta(Meal meal) =>
      '${formatRupiah(meal.price)} · ${meal.calories} kkal';
  String _sourceLabel(Meal meal) =>
      meal.source == MealSource.cook ? 'Masak sendiri' : 'Beli siap makan';

  Widget _heading(String label, {Widget? action}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      action ?? const SizedBox.shrink(),
    ],
  );

  Widget _detailButton(Meal meal) {
    final t = Theme.of(context);
    return TextButton(
      onPressed: () => widget.onDetail(meal),
      style: TextButton.styleFrom(
        foregroundColor: t.colorScheme.primary,
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        textStyle: t.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text('Lihat detail')),
          SizedBox(width: AppConstants.spaceXs),
          Icon(Icons.arrow_outward_rounded, size: 14),
        ],
      ),
    );
  }

  Widget _addButton(Meal meal) {
    final c = Theme.of(context).colorScheme;
    return IconButton.filledTonal(
      tooltip: 'Tambahkan ${meal.name} ke rencana',
      onPressed: () => widget.onSelect(meal),
      style: IconButton.styleFrom(
        backgroundColor: c.surfaceContainerHigh,
        foregroundColor: c.primary,
        minimumSize: const Size(36, 36),
        maximumSize: const Size(36, 36),
        fixedSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: const CircleBorder(),
      ),
      icon: const Icon(Icons.add_rounded, size: 18),
    );
  }

  Widget _featuredName(Meal meal) {
    final style =
        Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700, height: 1.3) ??
        const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.3);
    final painter = TextPainter(
      text: TextSpan(text: 'Ag\nAg', style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return SizedBox(
      height: height,
      child: Text(
        meal.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }

  Widget _featured(Meal meal) {
    final t = Theme.of(context);
    return SizedBox(
      width: 144,
      child: Material(
        color: t.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => widget.onDetail(meal),
                borderRadius: BorderRadius.circular(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _image(meal, 124, 116),
                    const SizedBox(height: AppConstants.spaceSm),
                    _featuredName(meal),
                    const SizedBox(height: AppConstants.spaceXs),
                    Text(
                      formatRupiah(meal.price),
                      style: t.textTheme.bodySmall?.copyWith(
                        color: t.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _detailButton(meal),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recipe(Meal meal) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return Material(
      color: c.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            InkWell(
              onTap: () => widget.onDetail(meal),
              borderRadius: BorderRadius.circular(14),
              child: _image(meal, 80, 104),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sourceLabel(meal),
                    style: t.textTheme.labelSmall?.copyWith(color: c.primary),
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    meal.name,
                    style: t.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    _meta(meal),
                    style: t.textTheme.bodySmall?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _detailButton(meal),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceXs),
                      _addButton(meal),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final eligible = widget.meals
        .where(
          (m) =>
              !matchesAllergy(m, widget.allergies) &&
              widget.preferences.matches(m),
        )
        .toList();
    const categories = ['Sarapan', 'Makan Siang', 'Makan Malam'];
    final query = _search.text.trim().toLowerCase();
    final results = rankProfileMeals(
      eligible.where(
        (m) =>
            (_source == null || m.source == _source) &&
            (_category == null ||
                m.category.trim().toLowerCase() == _category!.toLowerCase()) &&
            m.name.toLowerCase().contains(query),
      ),
      widget.preferences,
      focus: widget.focus,
    ).toList();
    final filtered = query.isNotEmpty || _source != null || _category != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() => _visible = 12),
          style: t.textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: c.onSurface,
          ),
          cursorColor: c.primary,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            hintStyle: t.textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: c.onSurfaceVariant.withAlpha(180),
            ),
            hintText: 'Cari resep atau menu',
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 20,
              color: c.onSurfaceVariant,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 48,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () => setState(() {
                      _search.clear();
                      _visible = 12;
                    }),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
            filled: true,
            fillColor: c.surfaceContainerLowest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              borderSide: BorderSide(color: c.outlineVariant.withAlpha(150)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              borderSide: BorderSide(color: c.outlineVariant.withAlpha(150)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              borderSide: BorderSide(color: c.primary),
            ),
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm + 4),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < categories.length; i++) ...[
                if (i > 0) const SizedBox(width: AppConstants.spaceSm),
                Expanded(
                  child: _chip(
                    categories[i],
                    _category == categories[i],
                    () => setState(() {
                      _category = _category == categories[i]
                          ? null
                          : categories[i];
                      _visible = 12;
                    }),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final source in [
                MealSource.cook,
                ...MealSource.values.where((s) => s != MealSource.cook).take(1),
              ]) ...[
                if (source != MealSource.cook)
                  const SizedBox(width: AppConstants.spaceSm),
                Expanded(
                  child: _chip(
                    source == MealSource.cook
                        ? 'Masak sendiri'
                        : 'Beli siap makan',
                    _source == source,
                    () => setState(() {
                      _source = _source == source ? null : source;
                      _visible = 12;
                    }),
                    outlined: true,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceMd + 4),
        if (!filtered && results.length > 3) ...[
          _heading('Pilihan untukmu'),
          const SizedBox(height: AppConstants.spaceSm + 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final meal in results.take(6)) ...[
                    if (meal != results.first) const SizedBox(width: AppConstants.spaceSm + 4),
                    _featured(meal),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
        ],
        _heading(
          filtered ? 'Hasil pencarian' : 'Semua resep & menu',
          action: filtered
              ? TextButton(onPressed: _reset, child: const Text('Reset'))
              : null,
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (results.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 32,
                  color: c.onSurfaceVariant,
                ),
                const SizedBox(height: AppConstants.spaceSm),
                const Text(
                  'Tidak ada menu yang sesuai',
                  textAlign: TextAlign.center,
                ),
                Text(
                  'Coba ubah pencarian atau filter. Preferensi dan alergi tetap diterapkan.',
                  textAlign: TextAlign.center,
                  style: t.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        for (final meal in results.take(_visible))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _recipe(meal),
          ),
        if (results.length > _visible)
          OutlinedButton(
            onPressed: () => setState(() => _visible += 12),
            child: const Text('Tampilkan lebih banyak'),
          ),
      ],
    );
  }
}
