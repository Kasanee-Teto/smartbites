// Owner: Edbert | FR: FR-24, FR-25, FR-33, FR-34
// Design: stitch_smartbites_meal_budget_planner/smartbites_air_food_waste/code.html

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/app_colors.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/status_badge.dart';
import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/food_waste/widgets/waste_item_tile.dart';
import 'package:budget_bites/features/meals/logic/meal_planning.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/logic/pantry_stock_values.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _Suggestion {
  const _Suggestion(this.name, this.fullPrice, {this.fromPantry = false});

  final String name;
  final int? fullPrice;
  final bool fromPantry;
}

class FoodWasteScreen extends StatefulWidget {
  const FoodWasteScreen({
    super.key,
    this.records = const [],
    this.onAddRecord,
    this.onDeleteRecord,
    this.pantryItems = const [],
    this.recentMeals = const [],
    this.noWasteMarked = false,
    this.onMarkNoWaste,
    this.onAddPantryRecord,
    this.onManagePantry,
    this.onScan,
    this.now,
  });

  static const List<String> reasonOptions = [
    'Basi / Busuk',
    'Beli Kebanyakan',
    'Sisa Piring',
    'Lupa Diolah',
  ];

  final List<WasteRecord> records;
  final ValueChanged<WasteRecord>? onAddRecord;
  final ValueChanged<String>? onDeleteRecord;
  final void Function(WasteRecord, String)? onAddPantryRecord;
  final VoidCallback? onManagePantry;
  final Future<({String name, int? price})?> Function()? onScan;
  final List<PantryItem> pantryItems;
  final List<Meal> recentMeals;
  final bool noWasteMarked;
  final VoidCallback? onMarkNoWaste;
  final DateTime? now;

  @override
  State<FoodWasteScreen> createState() => _FoodWasteScreenState();
}

class _FoodWasteScreenState extends State<FoodWasteScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  String _portion = WastePortions.setengah;
  String _reason = '';
  int? _fullPrice;
  String? _nameError;
  String? _selectedPantryName;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  List<_Suggestion> _suggestions() {
    final seen = <String>{};
    final result = <_Suggestion>[];
    for (final item in pantryStockValues(widget.pantryItems)) {
      if (seen.add(item.name)) {
        result.add(_Suggestion(item.name, item.price, fromPantry: true));
      }
    }
    for (final meal in widget.recentMeals) {
      if (seen.add(meal.name)) result.add(_Suggestion(meal.name, meal.price));
    }
    return result.take(8).toList();
  }

  void _selectSuggestion(_Suggestion suggestion) {
    setState(() {
      _nameController.text = suggestion.name;
      _nameError = null;
      _fullPrice = suggestion.fullPrice;
      _selectedPantryName = suggestion.fromPantry ? suggestion.name : null;
      final full = suggestion.fullPrice;
      _priceController.text = full == null
          ? ''
          : WastePortions.estimateLoss(_portion, full).toString();
    });
  }

  void _selectPortion(String portion) {
    setState(() {
      _portion = portion;
      final full = _fullPrice;
      if (full != null) {
        _priceController.text = WastePortions.estimateLoss(
          portion,
          full,
        ).toString();
      }
    });
  }

  void _resetForm() {
    _nameController.clear();
    _priceController.clear();
    _portion = WastePortions.setengah;
    _reason = '';
    _fullPrice = null;
    _nameError = null;
    _selectedPantryName = null;
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Nama item wajib diisi');
      return;
    }

    final record = WasteRecord(
      id: 'wr_${DateTime.now().millisecondsSinceEpoch}',
      itemName: name,
      portion: _portion,
      reason: _reason,
      estimatedLoss: int.tryParse(_priceController.text) ?? 0,
      date: _now,
    );

    final pantryName = _selectedPantryName;
    if (pantryName != null && widget.onAddPantryRecord != null) {
      widget.onAddPantryRecord!(record, pantryName);
    } else {
      widget.onAddRecord?.call(record);
    }
    setState(_resetForm);
  }

  Future<void> _scan() async {
    final result = await widget.onScan?.call();
    if (!mounted || result == null) return;
    _selectSuggestion(_Suggestion(result.name, result.price));
  }

  int _monthlyLoss() {
    final now = _now;
    return widget.records
        .where((r) => r.date.year == now.year && r.date.month == now.month)
        .fold<int>(0, (sum, r) => sum + r.estimatedLoss);
  }

  List<WasteRecord> _sortedRecords() {
    return List<WasteRecord>.from(widget.records)
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<Widget> _withGaps(List<Widget> children) {
    return [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: AppConstants.spaceMd),
        children[i],
      ],
    ];
  }

  Widget _buildForm(ThemeData theme) {
    final colors = theme.colorScheme;
    final suggestions = _suggestions();
    final pantryMatch = pantryStockValues(widget.pantryItems)
        .where(
          (item) =>
              item.name.toLowerCase() ==
              _nameController.text.trim().toLowerCase(),
        )
        .firstOrNull;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Catat Makanan Terbuang', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppConstants.spaceMd),
            if (widget.onScan != null)
              OutlinedButton.icon(
                onPressed: _scan,
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Pindai makanan atau minuman'),
              ),
            const SizedBox(height: AppConstants.spaceMd),
            if (widget.onManagePantry != null &&
                expiredPantryItems(widget.pantryItems, _now).isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(
                  '${expiredPantryItems(widget.pantryItems, _now).length} bahan kedaluwarsa di pantry',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Kelola bahan untuk buang dan catat stok',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onManagePantry,
              ),
            const SizedBox(height: AppConstants.spaceSm),
            if (suggestions.isNotEmpty) ...[
              Text('Pilih item', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppConstants.spaceSm),
              Wrap(
                spacing: AppConstants.spaceSm,
                runSpacing: AppConstants.spaceSm,
                children: [
                  for (final s in suggestions)
                    ChoiceChip(
                      label: Text(s.name),
                      selected:
                          _nameController.text == s.name &&
                          (s.fromPantry
                              ? _selectedPantryName == s.name
                              : _selectedPantryName == null),
                      onSelected: (_) => _selectSuggestion(s),
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceMd),
            ],
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelStyle: WidgetStateTextStyle.resolveWith(
                  (states) => TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: states.contains(WidgetState.error)
                        ? colors.error
                        : states.contains(WidgetState.focused)
                        ? colors.onSurfaceVariant.withAlpha(180)
                        : colors.onSurfaceVariant,
                  ),
                ),
                hintStyle: WidgetStateTextStyle.resolveWith(
                  (states) => TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: states.contains(WidgetState.error)
                        ? colors.error
                        : states.contains(WidgetState.focused)
                        ? colors.onSurfaceVariant.withAlpha(180)
                        : colors.onSurfaceVariant,
                  ),
                ),
                labelText: 'Nama item',
                hintText: 'Contoh: Sawi Putih',
                errorText: _nameError,
              ),
              onChanged: (_) => setState(() {
                _nameError = null;
                if (_fullPrice != null) _priceController.clear();
                _fullPrice = null;
                _selectedPantryName = null;
              }),
            ),
            if (pantryMatch != null && widget.onAddPantryRecord != null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kurangi stok pantry'),
                value: _selectedPantryName == pantryMatch.name,
                onChanged: (selected) {
                  if (selected == true) {
                    _selectSuggestion(
                      _Suggestion(
                        pantryMatch.name,
                        pantryMatch.price,
                        fromPantry: true,
                      ),
                    );
                  } else {
                    setState(() => _selectedPantryName = null);
                  }
                },
              ),
            const SizedBox(height: AppConstants.spaceMd),
            Text('Porsi', style: theme.textTheme.labelLarge),
            if (_selectedPantryName != null && widget.onAddPantryRecord != null)
              Text(
                'Porsi akan mengurangi stok $_selectedPantryName di pantry.',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: AppConstants.spaceSm),
            Wrap(
              spacing: AppConstants.spaceSm,
              children: [
                for (final p in WastePortions.all)
                  ChoiceChip(
                    label: Text(p),
                    selected: _portion == p,
                    onSelected: (_) => _selectPortion(p),
                  ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: const InputDecoration(
                labelText: 'Estimasi kerugian (opsional)',
                labelStyle: TextStyle(fontSize: 14),
                prefixText: 'Rp ',
              ),
              onChanged: (_) => _fullPrice = null,
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Text('Alasan (opsional)', style: theme.textTheme.labelLarge),
            const SizedBox(height: AppConstants.spaceSm),
            Wrap(
              spacing: AppConstants.spaceSm,
              runSpacing: AppConstants.spaceSm,
              children: [
                for (final r in FoodWasteScreen.reasonOptions)
                  ChoiceChip(
                    label: Text(r),
                    selected: _reason == r,
                    onSelected: (selected) {
                      setState(() => _reason = selected ? r : '');
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceMd),
            FilledButton.icon(
              onPressed: widget.onAddRecord == null ? null : _submit,
              icon: const Icon(Icons.add),
              label: const Text('Catat Makanan Terbuang'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoWasteCard(ThemeData theme) {
    final hasWasteToday = widget.records.any(
      (record) => sameDay(record.date, _now),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.eco, color: theme.colorScheme.primary),
                const SizedBox(width: AppConstants.spaceSm),
                Expanded(
                  child: Text(
                    'Catatan Harian',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (widget.noWasteMarked)
                  const StatusBadge(
                    label: 'Tercatat',
                    icon: Icons.check_circle_outline,
                    type: StatusBadgeType.success,
                  ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm),
            FilledButton.tonalIcon(
              onPressed: widget.noWasteMarked || hasWasteToday
                  ? null
                  : widget.onMarkNoWaste,
              icon: const Icon(Icons.check),
              label: const Text('Tidak ada yang terbuang hari ini'),
            ),
            if (hasWasteToday)
              const Text('Sudah ada catatan sisa makanan hari ini.'),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.savings_outlined,
                  color: AppColors.alertTerracotta,
                ),
                const SizedBox(width: AppConstants.spaceSm),
                Expanded(
                  child: Text(
                    'Kerugian Bulan Ini',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              formatRupiah(_monthlyLoss()),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.alertTerracotta,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
        ),
      ),
    );
  }

  Widget _buildHistory(ThemeData theme) {
    final sorted = _sortedRecords();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Riwayat Makanan Terbuang', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppConstants.spaceSm),
        Card(
          child: sorted.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                  child: Column(
                    children: [
                      Icon(
                        Icons.eco_outlined,
                        size: 40,
                        color: theme.colorScheme.primary.withAlpha(150),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      Text(
                        'Belum ada catatan makanan terbuang',
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final record in sorted)
                      WasteItemTile(
                        record: record,
                        onDelete: widget.onDeleteRecord,
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact =
            windowSizeFor(constraints.maxWidth) == WindowSize.compact;

        final form = _buildForm(theme);
        final noWaste = _buildNoWasteCard(theme);
        final summary = _buildSummaryCard(theme);
        final history = _buildHistory(theme);

        return SingleChildScrollView(
          // Ruang bawah agar tidak tertutup tombol Catat Cepat.
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceMd,
            AppConstants.spaceMd,
            AppConstants.spaceMd,
            96,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.maxContentWidth,
              ),
              child: isCompact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _withGaps([summary, noWaste, form, history]),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _withGaps([form]),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _withGaps([summary, noWaste, history]),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
