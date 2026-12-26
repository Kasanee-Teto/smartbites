// Owner: Jessica | Calendar, food diary, and local nutrition tracker.

import 'dart:async';

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/constants/app_routes.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/option_icon.dart';
import 'package:budget_bites/features/meals/logic/budget_status.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:budget_bites/features/meals/models/planned_meal.dart';
import 'package:budget_bites/features/meals/screens/meal_detail_screen.dart';
import 'package:budget_bites/features/meals/widgets/meal_card.dart';
import 'package:budget_bites/features/meals/widgets/meal_catalog.dart';
import 'package:budget_bites/features/meals/widgets/meal_editor_sheet.dart';
import 'package:budget_bites/features/meals/widgets/nutrition_summary.dart';
import 'package:budget_bites/features/meals/widgets/plan_header.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({
    required this.entries,
    required this.meals,
    required this.goals,
    required this.focus,
    required this.onSave,
    required this.onDelete,
    required this.onGoalsChanged,
    required this.nutritionGoalsBuilder,
    required this.onFocusChanged,
    required this.onAddToGrocery,
    this.allergies = const [],
    this.preferences = const MealPreferences(),
    this.pantry = const [],
    this.weeklyBudget = AppConstants.defaultWeeklyBudget,
    this.initialDate,
    this.now,
    this.onOpenPantry,
    this.onScanMeal,
    super.key,
  });
  final List<PlannedMeal> entries;
  final List<Meal> meals;
  final List<String> allergies;
  final MealPreferences preferences;
  final List<PantryItem> pantry;
  final Map<Nutrient, double> goals;
  final NutritionFocus focus;
  final int weeklyBudget;
  final DateTime? initialDate;
  final DateTime? now;
  final VoidCallback? onOpenPantry;
  final VoidCallback? onScanMeal;
  final ValueChanged<PlannedMeal> onSave;
  final ValueChanged<String> onDelete;
  final ValueChanged<Map<Nutrient, double>> onGoalsChanged;

  final Widget Function(Map<Nutrient, double> goals) nutritionGoalsBuilder;
  final ValueChanged<NutritionFocus> onFocusChanged;
  final void Function(Meal meal, double servings) onAddToGrocery;

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

enum _PlanSort { focus, time, price, calories, protein }

class _MealPlanScreenState extends State<MealPlanScreen> {
  late DateTime _date;
  int _section = 0;
  bool _week = false;
  Timer? _diaryTimer;
  DateTime get _now => widget.now ?? DateTime.now();
  _PlanSort _sort = _PlanSort.focus;

  Map<String, Meal> get _catalog => {for (final m in widget.meals) m.id: m};
  bool _matchesProfile(Meal meal) =>
      !matchesAllergy(meal, widget.allergies) &&
      widget.preferences.matches(meal);

  List<PlannedMeal> _entriesForDay(DateTime date) {
    final entries = mealsOnDay(widget.entries, date);
    if (_sort == _PlanSort.focus) {
      return sortPlannedMeals(entries, _catalog, widget.focus);
    }
    if (_sort == _PlanSort.time) return entries;
    final catalog = _catalog;
    double value(PlannedMeal entry) {
      final meal = catalog[entry.mealId];
      if (meal == null) return double.infinity;
      return switch (_sort) {
        _PlanSort.price => meal.price * entry.servings,
        _PlanSort.protein => -meal.nutrition.proteinGrams * entry.servings,
        _ => meal.calories * entry.servings,
      };
    }

    return entries..sort((a, b) {
      final order = value(a).compareTo(value(b));
      return order != 0 ? order : a.scheduledAt.compareTo(b.scheduledAt);
    });
  }

  List<PlannedMeal> _visibleEntries(DateTime date) =>
      _entriesForDay(date).where((entry) {
        final meal = _catalog[entry.mealId];
        return meal != null && (entry.isEaten || _matchesProfile(meal));
      }).toList();

  String get _sortLabel => switch (_sort) {
    _PlanSort.time => 'waktu makan',
    _PlanSort.price => 'harga terendah',
    _PlanSort.calories => 'kalori terendah',
    _PlanSort.protein => 'protein tertinggi',
    _PlanSort.focus => widget.focus.orderLabel,
  };

  @override
  void initState() {
    super.initState();
    _date = calendarDay(widget.initialDate ?? _now);
    if (widget.now == null) {
      _diaryTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted && _section == 1) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _diaryTimer?.cancel();
    super.dispose();
  }

  Future<void> _edit({
    PlannedMeal? entry,
    Meal? meal,
    double servings = 1,
    bool eaten = false,
    int? hour,
  }) {
    final now = _now;
    final diary = _section == 1;
    final selectedDate = calendarDay(
      entry?.scheduledAt ?? (diary ? now : _date),
    );
    final time = entry != null
        ? TimeOfDay.fromDateTime(entry.scheduledAt)
        : hour != null
        ? TimeOfDay(hour: hour, minute: 0)
        : sameDay(selectedDate, now)
        ? TimeOfDay.fromDateTime(now)
        : const TimeOfDay(hour: 12, minute: 0);
    final category = time.hour < 11
        ? 'Sarapan'
        : time.hour < 18
        ? 'Makan Siang'
        : 'Makan Malam';
    final choices = widget.meals
        .where(
          (candidate) =>
              _matchesProfile(candidate) || candidate.id == entry?.mealId,
        )
        .toList();
    final matching = choices.where(
      (candidate) => candidate.category == category,
    );
    final other = choices.where((candidate) => candidate.category != category);
    final available = [
      ...rankProfileMeals(
        matching,
        widget.preferences,
        pantry: widget.pantry,
        date: selectedDate,
        servings: entry?.servings ?? servings,
        focus: widget.focus,
      ),
      ...rankProfileMeals(
        other,
        widget.preferences,
        pantry: widget.pantry,
        date: selectedDate,
        servings: entry?.servings ?? servings,
        focus: widget.focus,
      ),
    ];
    if (entry != null &&
        !available.any((candidate) => candidate.id == entry.mealId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Menu tidak tersedia. Hapus jadwal lalu pilih menu baru.',
          ),
        ),
      );
      return Future<void>.value();
    }
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tidak ada menu sesuai preferensi dan alergi yang tercatat.',
          ),
        ),
      );
      return Future<void>.value();
    }
    return showModalBottomSheet<PlannedMeal>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => MealEditorSheet(
        meals: available,
        date: selectedDate,
        entry: entry,
        initialMeal: available.any((candidate) => candidate.id == meal?.id)
            ? meal
            : null,
        initialServings: servings,
        initialEaten: eaten,
        initialTime: time,
        allergies: widget.allergies,
      ),
    ).then((result) {
      if (result != null && mounted) {
        widget.onSave(result);
        setState(() {
          if (!diary) {
            _date = calendarDay(result.scheduledAt);
            _section = 0;
          }
        });
      }
    });
  }

  Future<void> _pickDate() {
    return showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Pilih tanggal rencana',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    ).then((result) {
      if (result != null && mounted) setState(() => _date = result);
    });
  }

  Future<void> _goals() {
    return showModalBottomSheet<Map<Nutrient, double>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => widget.nutritionGoalsBuilder(widget.goals),
    ).then((result) {
      if (result != null && mounted) widget.onGoalsChanged(result);
    });
  }

  void _detail(Meal meal, {PlannedMeal? entry}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: AppRoutes.mealDetail, arguments: meal.id),
        builder: (detailContext) => MealDetailScreen(
          meal: meal,
          userAllergies: widget.allergies,
          initialServings: entry?.servings ?? 1,
          actions: entry == null
              ? const []
              : [
                  PopupMenuButton<String>(
                    tooltip: 'Tindakan menu',
                    onSelected: (action) async {
                      Navigator.of(detailContext).pop();
                      if (action == 'edit') await _edit(entry: entry);
                      if (action == 'delete') widget.onDelete(entry.id);
                      if (action == 'eaten') _toggle(entry, !entry.isEaten);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Ubah jadwal'),
                      ),
                      PopupMenuItem(
                        value: 'eaten',
                        child: Text(
                          entry.isEaten
                              ? 'Batalkan catatan makan'
                              : 'Tandai dimakan',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus menu'),
                      ),
                    ],
                  ),
                ],
          onAddToGrocery: widget.onAddToGrocery,
          onPlan: (selected, servings) =>
              _planFromDetail(detailContext, selected, servings),
        ),
      ),
    );
  }

  Future<void> _planFromDetail(
    BuildContext detailContext,
    Meal meal,
    double servings,
  ) {
    Navigator.of(detailContext).pop();
    return _edit(meal: meal, servings: servings);
  }

  Future<void> _addAt(DateTime date, int hour) {
    setState(() => _date = date);
    return _edit(hour: hour);
  }

  void _toggle(PlannedMeal entry, bool eaten) {
    if (eaten && calendarDay(entry.scheduledAt).isAfter(calendarDay(_now))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tanggal mendatang belum bisa dicatat dimakan'),
        ),
      );
      return;
    }
    widget.onSave(entry.copyWith(isEaten: eaten));
  }

  Widget _entry(PlannedMeal entry) {
    final meal = _catalog[entry.mealId];
    if (meal == null) {
      return ListTile(
        title: const Text('Menu tidak tersedia'),
        trailing: IconButton(
          onPressed: () => widget.onDelete(entry.id),
          tooltip: 'Hapus menu',
          icon: const Icon(Icons.delete_outline),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MealCard(
        key: ValueKey('plan_${entry.id}'),
        meal: meal,
        servings: entry.servings,
        time: mealTimeLabel(entry.scheduledAt),
        isEaten: entry.isEaten,
        hasAllergy: matchesAllergy(meal, widget.allergies),
        compactPlan: _section != 2,
        showEatenChecklist: _section == 1,
        preferenceMismatch: !widget.preferences.matches(meal),
        onTap: () => _detail(meal, entry: entry),
        onEdit: () => _edit(entry: entry),
        onDelete: () => widget.onDelete(entry.id),
        onEatenChanged: (value) => _toggle(entry, value),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final monday = mondayOf(_date);
    final weekEntries = widget.entries
        .where(
          (entry) =>
              !entry.scheduledAt.isBefore(monday) &&
              entry.scheduledAt.isBefore(calendarDay(monday, 7)),
        )
        .toList();
    return WeeklyPlanSummary(
      cost: weeklyTotal(weekEntries, widget.meals),
      budget: widget.weeklyBudget,
      count: weekEntries.length,
    );
  }

  Future<void> _focusPicker() {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppConstants.spaceXs,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.spaceXs),
                child: Text(
                  'Fokus rencana makan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final focus in NutritionFocus.values)
                ListTile(
                  leading: OptionIcon(
                    icon: switch (focus) {
                      NutritionFocus.general => Icons.restaurant_menu,
                      NutritionFocus.cholesterol => Icons.water_drop_outlined,
                      NutritionFocus.heart => Icons.favorite_rounded,
                      NutritionFocus.budget =>
                        Icons.account_balance_wallet_outlined,
                      NutritionFocus.protein => Icons.fitness_center,
                    },
                    color: focus == NutritionFocus.protein
                        ? Colors.blue.shade700
                        : focus == NutritionFocus.heart
                        ? Colors.red.shade700
                        : focus == NutritionFocus.cholesterol
                        ? Colors.orange.shade800
                        : Colors.green.shade700,
                  ),
                  selected: focus == widget.focus,
                  selectedTileColor: Theme.of(context).colorScheme.primary
                      .withAlpha(18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  trailing: focus == widget.focus
                      ? const Icon(Icons.check_circle)
                      : null,
                  title: Text(focus.label),
                  subtitle: Text('Prioritas: ${focus.orderLabel}'),
                  onTap: () {
                    setState(() {
                      _sort = _PlanSort.focus;
                    });
                    widget.onFocusChanged(focus);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _focusButton() {
    final colors = EditorialTheme.of(context);
    return TextButton(
      onPressed: _focusPicker,
      style: TextButton.styleFrom(
        foregroundColor: colors.green,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Icon(Icons.tune, size: 18),
          Text(
            'Fokus: ${widget.focus.label}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const Icon(Icons.keyboard_arrow_down, size: 16),
        ],
      ),
    );
  }

  Widget _navigation() {
    final colors = EditorialTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Semantics(
                selected: _section == i,
                child: TextButton(
                  key: ValueKey('meal_section_button_$i'),
                  onPressed: () => setState(() => _section = i),
                  style: TextButton.styleFrom(
                    foregroundColor: _section == i
                        ? colors.green
                        : colors.muted,
                    minimumSize: const Size(0, 52),
                    padding: EdgeInsets.zero,
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _section == i
                              ? colors.green
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      ['Rencana', 'Gizi', 'Resep'][i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateBar({required double daySpacing}) => PlanDateStrip(
    date: _date,
    spacing: daySpacing,
    onPick: _pickDate,
    onPrevious: () =>
        setState(() => _date = calendarDay(_date, _week ? -7 : -1)),
    onNext: () => setState(() => _date = calendarDay(_date, _week ? 7 : 1)),
    onSelect: (date) => setState(() => _date = date),
  );

  Widget _calendar() {
    final colors = EditorialTheme.of(context);
    final visible = _visibleEntries(_date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            if (widget.onOpenPantry != null)
              TextButton.icon(
                onPressed: widget.onOpenPantry,
                style: TextButton.styleFrom(
                  foregroundColor: colors.green,
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.list, size: 20),
                label: const Text(
                  'Bahan hari ini',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            TextButton.icon(
              onPressed: widget.meals.isEmpty ? null : _edit,
              style: TextButton.styleFrom(
                foregroundColor: colors.green,
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.add),
              label: const Text(
                'Tambah menu',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        Semantics(
          header: true,
          child: Text('Rencana makan', style: colors.heading(size: 24)),
        ),
        const SizedBox(height: AppConstants.spaceXs),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            PopupMenuButton<String>(
              tooltip: 'Urutkan rencana dan tampilan kalender',
              onSelected: (value) => setState(() {
                if (value == 'week') {
                  _week = !_week;
                } else {
                  _sort = _PlanSort.values.byName(value);
                }
              }),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'time', child: Text('Waktu makan')),
                const PopupMenuItem(
                  value: 'price',
                  child: Text('Harga terendah'),
                ),
                const PopupMenuItem(
                  value: 'calories',
                  child: Text('Kalori terendah'),
                ),
                const PopupMenuItem(
                  value: 'focus',
                  child: Text('Sesuai fokus gizi'),
                ),
                PopupMenuItem(
                  value: 'week',
                  child: Text(_week ? 'Tampilan hari' : 'Tampilan minggu'),
                ),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Align(
                  widthFactor: 1,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Urutan: $_sortLabel',
                    style: TextStyle(color: colors.muted, fontSize: 13),
                  ),
                ),
              ),
            ),
            _focusButton(),
          ],
        ),
        const SizedBox(height: 12),
        if (_week)
          _weekCalendar()
        else ...[
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Tidak ada menu sesuai profil pada tanggal ini',
                style: TextStyle(color: colors.muted),
              ),
            ),
          for (final entry in visible) _entry(entry),
          for (final (hour, category) in dailyMealSlots)
            if (!visible.any((entry) => isInMealSlot(entry.scheduledAt, hour)))
              ListTile(
                title: Text(
                  '$category · ${mealTimeLabel(DateTime(_date.year, _date.month, _date.day, hour))}',
                ),
                subtitle: const Text('Belum ada menu untuk waktu ini'),
                trailing: const Icon(Icons.add),
                onTap: () => _addAt(_date, hour),
              ),
        ],
      ],
    );
  }

  String _entryPortion(PlannedMeal entry) =>
      '${nutrientNumber(entry.servings)} porsi'
      '${entry.isEaten ? ' | Dimakan' : ''}';

  int _period(DateTime date) => date.hour < 11
      ? 0
      : date.hour < 18
      ? 1
      : 2;

  Widget _weekCalendar() {
    final monday = mondayOf(_date);
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = windowSizeFor(constraints.maxWidth) == WindowSize.expanded
            ? constraints.maxWidth
            : 1372.0;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Table(
              border: TableBorder.all(
                color: colors.outlineVariant.withAlpha(100),
              ),
              columnWidths: const {0: FixedColumnWidth(84)},
              children: [
                TableRow(
                  decoration: BoxDecoration(color: colors.surfaceContainerLow),
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Waktu'),
                    ),
                    for (var d = 0; d < 7; d++)
                      TextButton(
                        onPressed: () => setState(() {
                          _date = calendarDay(monday, d);
                          _week = false;
                        }),
                        child: Text(
                          '${shortDays[d]} ${calendarDay(monday, d).day}',
                        ),
                      ),
                  ],
                ),
                for (var period = 0; period < dailyMealSlots.length; period++)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(['Pagi', 'Siang', 'Malam'][period]),
                      ),
                      for (var d = 0; d < 7; d++)
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 130),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final entry
                                    in _visibleEntries(calendarDay(monday, d))
                                        .where(
                                          (e) =>
                                              _period(e.scheduledAt) == period,
                                        ))
                                  Card(
                                    child: InkWell(
                                      onTap: () => _edit(entry: entry),
                                      child: Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              mealTimeLabel(entry.scheduledAt),
                                              style: TextStyle(
                                                color: colors.primary,
                                              ),
                                            ),
                                            Text(
                                              _catalog[entry.mealId]?.name ??
                                                  'Menu tidak tersedia',
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(_entryPortion(entry)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  tooltip: 'Tambah menu ${shortDays[d]}',
                                  onPressed: widget.meals.isEmpty
                                      ? null
                                      : () => _addAt(
                                          calendarDay(monday, d),
                                          dailyMealSlots[period].$1,
                                        ),
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _nutrition() {
    final now = _now;
    final today = mealsOnDay(widget.entries, now);
    final eaten = today.where((entry) => entry.isEaten).toList();
    final due = today
        .where(
          (entry) =>
              !entry.isEaten &&
              !entry.scheduledAt.isAfter(now) &&
              _catalog.containsKey(entry.mealId),
        )
        .lastOrNull;
    final colors = EditorialTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _goals,
            icon: const Icon(Icons.tune),
            label: const Text('Target & batas'),
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm + 4),
        if (due != null) ...[_mealReminder(due), const SizedBox(height: AppConstants.spaceSm + 4)],
        NutritionSummary(
          entries: eaten,
          meals: widget.meals,
          goals: widget.goals,
          focus: widget.focus == NutritionFocus.budget
              ? NutritionFocus.general
              : widget.focus,
          allNutrients: true,
        ),
        const SizedBox(height: AppConstants.spaceMd),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [Text('Catatan makan', style: colors.heading(size: 24))],
        ),
        Text(
          '${eaten.length} dari ${today.length} menu tercatat dimakan hari ini',
          style: TextStyle(color: colors.muted, fontSize: 13),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (today.isEmpty) const Text('Belum ada catatan makan hari ini'),
        for (final entry in today) _entry(entry),
        const SizedBox(height: AppConstants.spaceMd),
        NutritionTrend(entries: widget.entries, meals: widget.meals, date: now),
      ],
    );
  }

  Widget _mealReminder(PlannedMeal due) {
    final colors = EditorialTheme.of(context);
    final meal = _catalog[due.mealId]!;
    final alternate = rankProfileMeals(
      widget.meals.where(
        (candidate) =>
            candidate.id != meal.id &&
            candidate.category == meal.category &&
            _matchesProfile(candidate),
      ),
      widget.preferences,
      pantry: widget.pantry,
      date: due.scheduledAt,
      servings: due.servings,
      focus: widget.focus,
    ).firstOrNull;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF9DB56D),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.schedule_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),

            const SizedBox(width: AppConstants.spaceSm + 4),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pengingat makan',
                    style: TextStyle(
                      color: colors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: AppConstants.spaceXs),

                  Text(
                    '${meal.category[0].toUpperCase()}'
                    '${meal.category.substring(1).toLowerCase()} '
                    'belum tercatat :(',
                    style: TextStyle(
                      color: colors.ink.withValues(alpha: 0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
                  Text(
                    'Pastikan catatan untuk ${meal.category.toLowerCase()} sudah diberikan checklist!',
                    style: TextStyle(
                      color: colors.ink.withValues(alpha: 0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),

                  if (alternate != null) ...[
                    const SizedBox(height: AppConstants.spaceXs),
                    Text(
                      'Alternatif: ${alternate.name}',
                      style: TextStyle(
                        color: colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (alternate != null) ...[
              const SizedBox(width: AppConstants.spaceXs),
              IconButton(
                onPressed: () =>
                    _edit(entry: due.copyWith(mealId: alternate.id)),
                tooltip: 'Pilih menu lain',
                icon: Icon(
                  Icons.swap_horiz_rounded,
                  color: colors.green,
                  size: 22,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _main() => LayoutBuilder(
    builder: (context, constraints) {
      final compact = windowSizeFor(constraints.maxWidth) == WindowSize.compact;
      final gutter = compact ? 16.0 : 24.0;
      return ListView(
        key: PageStorageKey('meal_section_$_section'),
        padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 32),
        children: [
          _navigation(),
          const SizedBox(height: AppConstants.spaceSm + 4),
          if (_section == 0)
            _header(context)
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _section == 1 ? 'Catatan gizi' : 'Resep & menu',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (_section == 1)
                    const SizedBox(height: AppConstants.spaceXs),
                  if (_section == 1)
                    Text(
                      'Asupan dari makanan hari ini',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          if (_section == 0) ...[
            const SizedBox(height: AppConstants.spaceSm),
            _dateBar(
              daySpacing: compact ? AppConstants.spaceXs : AppConstants.spaceSm,
            ),
          ],
          const SizedBox(height: AppConstants.spaceSm + 4),
          if (widget.onScanMeal != null && _section != 0) ...[
            OutlinedButton.icon(
              onPressed: widget.onScanMeal,
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Pindai makanan'),
            ),
            const SizedBox(height: AppConstants.spaceSm + 4),
          ],
          if (_section == 0) _calendar(),
          if (_section == 1) ...[_nutrition()],
          if (_section == 2) ...[
            Align(alignment: Alignment.centerLeft, child: _focusButton()),
            const SizedBox(height: AppConstants.spaceXs),
            MealCatalog(
              meals: widget.meals,
              allergies: widget.allergies,
              focus: widget.focus,
              preferences: widget.preferences,
              onSelect: (meal) => _edit(meal: meal),
              onDetail: _detail,
            ),
          ],
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Material(
    color: EditorialTheme.of(context).background,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: _main(),
      ),
    ),
  );
}
