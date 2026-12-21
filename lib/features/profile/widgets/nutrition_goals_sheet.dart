// Owner: Jessica | Personal goals, no automatically prescribed limits.

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:flutter/material.dart';

class NutritionGoalsSheet extends StatefulWidget {
  const NutritionGoalsSheet({required this.goals, super.key});

  final Map<Nutrient, double> goals;

  @override
  State<NutritionGoalsSheet> createState() => _NutritionGoalsSheetState();
}

class _NutritionGoalsSheetState extends State<NutritionGoalsSheet> {
  late final Map<Nutrient, double> _goals;

  static const double _maxValue = 1000000;

  @override
  void initState() {
    super.initState();

    _goals = Map<Nutrient, double>.from(widget.goals);
  }

  // ----------------------------------------------------------
  // NUTRIENT GROUPING
  // ----------------------------------------------------------

  bool _isMicronutrient(Nutrient nutrient) {
    final label = nutrient.label.toLowerCase();

    return label.contains('vitamin') ||
        label.contains('kalsium') ||
        label.contains('zat besi') ||
        label.contains('kalium');
  }

  List<Nutrient> get _mainTargets =>
      Nutrient.values.where((n) => !n.isLimit && !_isMicronutrient(n)).toList();

  List<Nutrient> get _consumptionLimits =>
      Nutrient.values.where((n) => n.isLimit).toList();

  List<Nutrient> get _micronutrients =>
      Nutrient.values.where((n) => !n.isLimit && _isMicronutrient(n)).toList();

  // ----------------------------------------------------------
  // NUMERIC ADJUSTMENT
  // ----------------------------------------------------------

  double _stepFor(Nutrient nutrient) {
    final label = nutrient.label.toLowerCase();

    if (label.contains('kalori')) return 50;
    if (label.contains('protein')) return 5;
    if (label.contains('karbohidrat')) return 5;
    if (label.contains('lemak total')) return 5;
    if (label.contains('lemak jenuh')) return 1;
    if (label.contains('lemak trans')) return 0.1;
    if (label.contains('serat')) return 1;
    if (label.contains('gula total')) return 5;
    if (label.contains('gula tambahan')) return 1;
    if (label.contains('natrium')) return 50;
    if (label.contains('kolesterol')) return 10;
    if (label.contains('vitamin')) return 1;
    if (label.contains('kalsium')) return 50;
    if (label.contains('zat besi')) return 1;
    if (label.contains('kalium')) return 50;

    return 1;
  }

  void _changeValue(Nutrient nutrient, double multiplier) {
    final current = _goals[nutrient] ?? 0.0;
    final step = _stepFor(nutrient);

    final next = double.parse(
      (current + step * multiplier).clamp(0.0, _maxValue).toStringAsFixed(4),
    );

    setState(() {
      if (next <= 0) {
        _goals.remove(nutrient);
      } else {
        _goals[nutrient] = next;
      }
    });
  }

  String _formatValue(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
  }

  // ----------------------------------------------------------
  // MAIN LAYOUT
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDragHandle(colors),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildHeader(context, theme, colors),
                ),

                const SizedBox(height: 20),

                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSection(
                          theme,
                          colors,
                          title: 'Target utama',
                          icon: Icons.track_changes_rounded,
                          nutrients: _mainTargets,
                          initiallyExpanded: true,
                        ),

                        const SizedBox(height: 12),

                        _buildSection(
                          theme,
                          colors,
                          title: 'Batas konsumsi',
                          icon: Icons.shield_outlined,
                          nutrients: _consumptionLimits,
                        ),

                        const SizedBox(height: 12),

                        _buildSection(
                          theme,
                          colors,
                          title: 'Vitamin & mineral',
                          icon: Icons.eco_outlined,
                          nutrients: _micronutrients,
                        ),

                        const SizedBox(height: AppConstants.spaceMd),
                      ],
                    ),
                  ),
                ),

                _buildFooter(context, theme, colors),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // DRAG HANDLE
  // ----------------------------------------------------------

  Widget _buildDragHandle(ColorScheme colors) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 20),
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: colors.outlineVariant,
          borderRadius: BorderRadius.circular(100),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // HEADER
  // ----------------------------------------------------------

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Target & batas harian',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Atur target dan batas konsumsi harianmu.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: AppConstants.spaceSm),

        IconButton(
          tooltip: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.close_rounded, color: colors.onSurfaceVariant),
        ),
      ],
    );
  }

  // ----------------------------------------------------------
  // EXPANDABLE NUTRIENT CATEGORY
  // ----------------------------------------------------------

  Widget _buildSection(
    ThemeData theme,
    ColorScheme colors, {
    required String title,
    required IconData icon,
    required List<Nutrient> nutrients,
    bool initiallyExpanded = false,
  }) {
    if (nutrients.isEmpty) {
      return const SizedBox.shrink();
    }

    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: PageStorageKey<String>(title),
        initiallyExpanded: initiallyExpanded,
        maintainState: true,

        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,

        shape: const Border(),
        collapsedShape: const Border(),

        iconColor: colors.primary,
        collapsedIconColor: colors.onSurfaceVariant,

        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: colors.primary, size: 22),
        ),

        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
        ),

        subtitle: Text(
          '${nutrients.length} pengaturan',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),

        children: [
          const SizedBox(height: AppConstants.spaceSm),

          for (var i = 0; i < nutrients.length; i++) ...[
            _buildNutrientRow(theme, colors, nutrients[i]),

            if (i < nutrients.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: colors.outlineVariant.withAlpha(90),
              ),
          ],
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // REUSABLE NUTRIENT ROW
  // ----------------------------------------------------------

  Widget _buildNutrientRow(
    ThemeData theme,
    ColorScheme colors,
    Nutrient nutrient,
  ) {
    final value = _goals[nutrient] ?? 0.0;

    final information = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          nutrient.label,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),

        const SizedBox(height: AppConstants.spaceXs),

        Text(
          nutrient.unit,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    final control = _buildStepper(theme, colors, nutrient, value);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          if (constraints.maxWidth < 300 || textScale > 1.3) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                information,

                const SizedBox(height: AppConstants.spaceSm),

                Align(alignment: Alignment.centerRight, child: control),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: information),

              const SizedBox(width: 12),

              control,
            ],
          );
        },
      ),
    );
  }

  // ----------------------------------------------------------
  // REUSABLE NUMERIC STEPPER
  // ----------------------------------------------------------

  Widget _buildStepper(
    ThemeData theme,
    ColorScheme colors,
    Nutrient nutrient,
    double value,
  ) {
    final canDecrease = value > 0;
    final canIncrease = value < _maxValue;

    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceXs),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Decrease button
          _buildStepperButton(
            colors,
            icon: Icons.remove_rounded,
            tooltip: 'Kurangi ${nutrient.label}',
            onPressed: canDecrease ? () => _changeValue(nutrient, -1) : null,
            onLongPress: canDecrease ? () => _changeValue(nutrient, -10) : null,
          ),

          SizedBox(
            width: 64,
            child: Semantics(
              liveRegion: true,
              excludeSemantics: true,
              label: value == 0
                  ? '${nutrient.label}: belum diatur'
                  : '${nutrient.label}: '
                        '${_formatValue(value)} ${nutrient.unit}',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatValue(value),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: value > 0
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),

          _buildStepperButton(
            colors,
            icon: Icons.add_rounded,
            tooltip: 'Tambah ${nutrient.label}',
            onPressed: canIncrease ? () => _changeValue(nutrient, 1) : null,
            onLongPress: canIncrease ? () => _changeValue(nutrient, 10) : null,
            highlighted: true,
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // SECONDARY ADJUSTMENT BUTTON
  // ----------------------------------------------------------

  Widget _buildStepperButton(
    ColorScheme colors, {
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    required VoidCallback? onLongPress,
    bool highlighted = false,
  }) {
    final isEnabled = onPressed != null;

    return Tooltip(
      message: '$tooltip. Tahan untuk mengubah 10 langkah.',
      child: Semantics(
        button: true,
        enabled: isEnabled,
        label: tooltip,
        child: Material(
          color: highlighted && isEnabled
              ? colors.surfaceContainerHighest
              : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            onLongPress: onLongPress,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                icon,
                size: 22,
                color: isEnabled
                    ? colors.primary
                    : colors.onSurface.withAlpha(97),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // PRIMARY SAVE ACTION
  // ----------------------------------------------------------

  Widget _buildFooter(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: FilledButton(
        onPressed: () {
          final updatedGoals = <Nutrient, double>{
            for (final entry in _goals.entries)
              if (entry.value.isFinite &&
                  entry.value > 0 &&
                  entry.value <= _maxValue)
                entry.key: entry.value,
          };

          Navigator.of(context).pop(updatedGoals);
        },
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
        child: Text(
          'Simpan target',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.onPrimary,
          ),
        ),
      ),
    );
  }
}
