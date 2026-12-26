// Owner: Louis | FR: FR-30, FR-33, FR-34, FR-35 (PRD v1.2 — Option B Quick Log)
// Modal bottom sheet khusus 2 aksi di luar layar utama:
// 1. Catat Jajan / Makan di Luar (custom-first + chip isi cepat & nominal)
// 2. Catat Sisa Makanan (pengatur jumlah inline sesuai satuan stok pantry,
//    serta form manual makanan di luar pantry yang bisa dibuka saat perlu)

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/quantity_rules.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef ExternalMealLogCallback = void Function(
  String name,
  int cost, {
  String? replacedPlannedMealId,
});

const List<({String name, int cost})> _defaultExternalSuggestions = [
  (name: 'Warteg / Nasi Rames', cost: 15000),
  (name: 'Bakso / Mie Ayam', cost: 15000),
  (name: 'Gorengan / Camilan', cost: 8000),
  (name: 'Kopi / Es Teh', cost: 10000),
];

const List<int> _quickNominalPresets = [5000, 10000, 15000, 20000, 25000];

const List<String> _defaultWasteUnits = [
  'porsi',
  'g',
  'kg',
  'pcs',
  'butir',
  'ml',
  'ikat',
];

String _formatQty(double value) {
  if (!value.isFinite) return '0';
  final rounded = (value * 100).round() / 100;
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

double? _parseQty(String raw) {
  final normalized = raw.trim().replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  final parsed = double.tryParse(normalized);
  if (parsed == null || !parsed.isFinite || parsed <= 0) return null;
  return parsed;
}

/// Bottom sheet "Catat Cepat" yang difokuskan pada dua aksi di luar Beranda:
/// **Jajan / Makan di Luar** dan **Sisa Makanan**.
class QuickLogSheet extends StatefulWidget {
  const QuickLogSheet({
    required this.onLogExternalMeal,
    required this.onLogWaste,
    required this.onNoWaste,
    super.key,
    this.initialTab = 0,
    this.pantryItems = const [],
    this.pantryEntries = const [],
    this.recentExternalMeals = const [],
    this.hasWasteToday = false,
    this.replacingPlannedMealId,
    this.replacingMealName,
    this.onOpenWasteForm,
    this.onClose,
  });

  final int initialTab;
  final List<PantryItem> pantryItems;
  final List<({String name, int basePrice})> pantryEntries;
  final List<({String name, int cost})> recentExternalMeals;
  final bool hasWasteToday;
  final String? replacingPlannedMealId;
  final String? replacingMealName;
  final ExternalMealLogCallback onLogExternalMeal;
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

  // State tab 0: Jajan / Makan di Luar
  final _nameController = TextEditingController();
  final _costController = TextEditingController();
  String? _nameError;
  String? _costError;

  // State tab 1: Sisa Makanan (pantry inline + form non-pantry collapsible)
  final _wasteSearchController = TextEditingController();
  final _pantryQtyController = TextEditingController();
  final _wasteNameController = TextEditingController();
  final _wasteQtyController = TextEditingController();
  final _wasteLossController = TextEditingController();
  int? _selectedWasteIndex;
  bool _showAllWasteItems = false;
  bool _showManualWasteForm = false;
  String _wasteQuery = '';
  String _wasteUnit = 'porsi';
  String? _pantryQtyError;
  String? _wasteNameError;
  String? _wasteQtyError;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 1);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    _wasteSearchController.dispose();
    _pantryQtyController.dispose();
    _wasteNameController.dispose();
    _wasteQtyController.dispose();
    _wasteLossController.dispose();
    super.dispose();
  }

  List<({String name, int cost})> _externalSuggestions() {
    final seen = <String>{};
    final result = <({String name, int cost})>[];
    for (final item in [
      ...widget.recentExternalMeals,
      ..._defaultExternalSuggestions,
    ]) {
      final key = item.name.trim().toLowerCase();
      if (key.isEmpty || !seen.add(key)) continue;
      result.add((name: item.name.trim(), cost: item.cost));
    }
    return result.take(6).toList();
  }

  List<String> _wasteUnitOptions() {
    final units = List<String>.from(_defaultWasteUnits);
    if (!units.contains(_wasteUnit)) {
      units.add(_wasteUnit);
    }
    return units;
  }

  void _prefillExternalMeal(({String name, int cost}) suggestion) {
    setState(() {
      _nameController.text = suggestion.name;
      _costController.text = suggestion.cost > 0
          ? suggestion.cost.toString()
          : '';
      _nameError = null;
      _costError = null;
    });
  }

  void _submitCustomExternalMeal() {
    final name = _nameController.text.trim();
    final rawCost = _costController.text.replaceAll(RegExp('[^0-9]'), '');
    final cost = int.tryParse(rawCost) ?? 0;

    setState(() {
      _nameError = name.isEmpty ? 'Nama makanan wajib diisi' : null;
      _costError = cost <= 0 ? 'Masukkan nominal lebih dari Rp 0' : null;
    });

    if (_nameError != null || _costError != null) return;

    widget.onLogExternalMeal(
      name,
      cost,
      replacedPlannedMealId: widget.replacingPlannedMealId,
    );
  }

  ({
    bool hasStock,
    String unit,
    double totalQty,
    double maxQty,
    String imageAsset,
  })
  _pantryStockSummary(String name) {
    final key = name.trim().toLowerCase();
    final matchingBatches = widget.pantryItems
        .where(
          (stock) =>
              stock.quantity.isFinite &&
              stock.quantity > 0 &&
              stock.name.trim().toLowerCase() == key,
        )
        .toList();
    if (matchingBatches.isEmpty) {
      return (
        hasStock: false,
        unit: 'porsi',
        totalQty: 0,
        maxQty: 0,
        imageAsset: '',
      );
    }
    final rawUnit = matchingBatches.first.unit.trim();
    final unit = rawUnit.isEmpty ? 'porsi' : rawUnit;
    final totalQty = matchingBatches
        .where((stock) => stock.unit.trim().toLowerCase() == unit.toLowerCase())
        .fold<double>(0, (sum, stock) => sum + stock.quantity);
    final computedMax = QuantityRules.maximum(unit, totalQty);
    final maxQty = computedMax > 0 ? computedMax : totalQty;
    final imageAsset =
        matchingBatches
            .where((stock) => stock.imageAsset.isNotEmpty)
            .firstOrNull
            ?.imageAsset ??
        '';
    return (
      hasStock: totalQty > 0,
      unit: unit,
      totalQty: totalQty,
      maxQty: maxQty,
      imageAsset: imageAsset,
    );
  }

  void _selectWasteItem(int index) {
    setState(() {
      if (_selectedWasteIndex == index) {
        _selectedWasteIndex = null;
        _pantryQtyError = null;
        _pantryQtyController.clear();
        return;
      }
      _selectedWasteIndex = index;
      _showManualWasteForm = false;
      final summary = _pantryStockSummary(widget.pantryEntries[index].name);
      final initialQty = summary.hasStock && summary.maxQty > 0
          ? (summary.maxQty < 1 ? summary.maxQty : 1.0)
          : 1.0;
      _pantryQtyController.text = _formatQty(initialQty);
      _pantryQtyError = null;
    });
  }

  void _clearSelectedWasteItem() {
    _selectedWasteIndex = null;
    _pantryQtyError = null;
    _pantryQtyController.clear();
  }

  void _submitInlinePantryWaste(
    ({String name, int basePrice}) entry,
    ({
      bool hasStock,
      String unit,
      double totalQty,
      double maxQty,
      String imageAsset,
    })
    summary,
  ) {
    final qty = QuantityRules.parse(_pantryQtyController.text);
    final valid = summary.hasStock
        ? QuantityRules.isValid(summary.unit, qty, maximum: summary.maxQty)
        : (qty != null && qty.isFinite && qty > 0);
    if (!valid || qty == null) {
      setState(() {
        _pantryQtyError =
            summary.hasStock && qty != null && qty > summary.maxQty
            ? 'Maksimal ${_formatQty(summary.maxQty)} ${summary.unit}'
            : QuantityRules.hint(summary.unit);
      });
      return;
    }
    final estimatedLoss = entry.basePrice <= 0
        ? 0
        : summary.hasStock && summary.totalQty > 0
        ? (entry.basePrice * (qty / summary.totalQty)).round().clamp(
            0,
            entry.basePrice,
          )
        : entry.basePrice;
    final portion = '${_formatQty(qty)} ${summary.unit}';
    widget.onLogWaste(entry.name, portion, estimatedLoss);
  }

  void _submitWaste() {
    final name = _wasteNameController.text.trim();
    final qty = _parseQty(_wasteQtyController.text);
    final rawLoss = _wasteLossController.text.replaceAll(RegExp('[^0-9]'), '');
    final estimatedLoss = int.tryParse(rawLoss) ?? 0;

    setState(() {
      _wasteNameError = name.isEmpty
          ? 'Nama makanan / bahan wajib diisi'
          : null;
      _wasteQtyError = qty == null ? 'Isi jumlah lebih dari 0' : null;
    });

    if (_wasteNameError != null || _wasteQtyError != null) return;

    final portion = '${_formatQty(qty!)} $_wasteUnit';
    widget.onLogWaste(name, portion, estimatedLoss);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppConstants.spaceMd,
                0,
                AppConstants.spaceMd,
                AppConstants.spaceMd + viewInsetsBottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 16),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusFull,
                        ),
                      ),
                    ),
                  ),
                  _buildHeader(context, theme, colors),
                  const SizedBox(height: AppConstants.spaceMd),
                  _buildTabSwitcher(theme, colors),
                  const SizedBox(height: AppConstants.spaceMd),
                  Flexible(
                    child: SingleChildScrollView(
                      key: ValueKey(_selectedTab),
                      physics: const ClampingScrollPhysics(),
                      child: _selectedTab == 0
                          ? _buildExternalMealPane(theme, colors)
                          : _buildWastePane(theme, colors),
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

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.add_circle_outline_rounded, color: colors.primary),
        ),
        const SizedBox(width: AppConstants.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catat Cepat',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              Text(
                'Catat jajan di luar atau sisa makanan',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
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

  Widget _buildTabSwitcher(ThemeData theme, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spaceXs),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTabButton(
              index: 0,
              icon: Icons.storefront_outlined,
              label: 'Jajan / Makan di Luar',
              theme: theme,
              colors: colors,
            ),
          ),
          const SizedBox(width: AppConstants.spaceXs),
          Expanded(
            child: _buildTabButton(
              index: 1,
              icon: Icons.delete_outline_rounded,
              label: 'Sisa Makanan',
              theme: theme,
              colors: colors,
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
    required ColorScheme colors,
  }) {
    final isSelected = _selectedTab == index;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        borderRadius: BorderRadius.circular(AppConstants.radiusFull),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppConstants.minTouchTarget,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: isSelected ? colors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(AppConstants.radiusFull),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isSelected
                      ? colors.onPrimary
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppConstants.spaceSm),
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected
                          ? colors.onPrimary
                          : colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExternalMealPane(ThemeData theme, ColorScheme colors) {
    final replacingName = widget.replacingMealName;
    final suggestions = _externalSuggestions();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (replacingName != null && replacingName.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.secondaryFixed.withAlpha(140),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.swap_horiz_rounded,
                  size: 20,
                  color: colors.onSecondaryFixed,
                ),
                const SizedBox(width: AppConstants.spaceSm),
                Expanded(
                  child: Text(
                    'Mengganti menu: $replacingName',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSecondaryFixed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
        ],
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
          decoration: InputDecoration(
            labelStyle: AppTheme.inputLabelStyle(colors),
            hintStyle: AppTheme.inputHintStyle(theme),
            labelText: 'Nama makanan / jajan',
            hintText: 'Contoh: Nasi padang, Es teh, Mie ayam',
            errorText: _nameError,
            prefixIcon: const Icon(Icons.fastfood_outlined),
          ),
        ),
        const SizedBox(height: AppConstants.spaceMd),
        TextField(
          controller: _costController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(9),
          ],
          onChanged: (_) {
            if (_costError != null) setState(() => _costError = null);
          },
          onSubmitted: (_) => _submitCustomExternalMeal(),
          decoration: InputDecoration(
            labelStyle: AppTheme.inputLabelStyle(colors),
            hintStyle: AppTheme.inputHintStyle(theme),
            labelText: 'Biaya',
            prefixText: 'Rp ',
            hintText: '15000',
            errorText: _costError,
            prefixIcon: const Icon(Icons.payments_outlined),
          ),
        ),
        const SizedBox(height: AppConstants.spaceSm),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final amount in _quickNominalPresets)
              ActionChip(
                label: Text(formatRupiah(amount)),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: () {
                  setState(() {
                    _costController.text = amount.toString();
                    _costError = null;
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        Text(
          'Isi cepat (masih bisa diedit)',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppConstants.spaceXs),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final suggestion in suggestions)
              ActionChip(
                label: Text(
                  suggestion.cost > 0
                      ? '${suggestion.name} · ${formatRupiah(suggestion.cost)}'
                      : suggestion.name,
                ),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: () => _prefillExternalMeal(suggestion),
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceMd),
        FilledButton.icon(
          onPressed: _submitCustomExternalMeal,
          icon: const Icon(Icons.check_rounded),
          label: const Text('Catat Pengeluaran'),
        ),
      ],
    );
  }

  Widget _buildWastePane(ThemeData theme, ColorScheme colors) {
    final entries = widget.pantryEntries;
    final matches = [
      for (var index = 0; index < entries.length; index++)
        if (entries[index].name.toLowerCase().contains(_wasteQuery)) index,
    ];
    final visible = _showAllWasteItems ? matches : matches.take(3);
    final units = _wasteUnitOptions();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.eco_outlined,
                  color: widget.hasWasteToday
                      ? colors.onSurfaceVariant
                      : colors.primary,
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tanpa sisa makanan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.hasWasteToday
                          ? 'Hari ini sudah ada catatan sisa makanan.'
                          : 'Tandai hari ini bebas sisa & jaga streak.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              IconButton.filled(
                tooltip: 'Catat tanpa sisa',
                onPressed: widget.hasWasteToday ? null : widget.onNoWaste,
                style: IconButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  minimumSize: const Size(
                    AppConstants.minTouchTarget,
                    AppConstants.minTouchTarget,
                  ),
                ),
                icon: const Icon(Icons.done_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppConstants.spaceMd),
        Row(
          children: [
            Expanded(
              child: Text(
                'Sisa bahan pantry',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${entries.length} bahan',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceSm),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              widget.pantryItems.isEmpty
                  ? 'Belum ada bahan di pantry.'
                  : 'Data bahan belum tersedia untuk catat cepat.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          Text(
            'Pilih bahan, lalu atur jumlah yang terbuang.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          if (_showAllWasteItems) ...[
            TextField(
              controller: _wasteSearchController,
              onChanged: (value) => setState(() {
                _wasteQuery = value.trim().toLowerCase();
                _clearSelectedWasteItem();
              }),
              decoration: InputDecoration(
                hintStyle: AppTheme.inputHintStyle(theme),
                hintText: 'Cari bahan pantry',
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (matches.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Bahan tidak ditemukan.'),
            )
          else
            for (final index in visible) ...[
              _buildWasteItem(index, theme, colors),
              const SizedBox(height: AppConstants.spaceSm),
            ],
          if (entries.length > 3)
            TextButton.icon(
              onPressed: () => setState(() {
                _showAllWasteItems = !_showAllWasteItems;
                _wasteQuery = '';
                _wasteSearchController.clear();
                _clearSelectedWasteItem();
              }),
              icon: Icon(
                _showAllWasteItems
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              label: Text(
                _showAllWasteItems
                    ? 'Tampilkan lebih sedikit'
                    : 'Lihat semua ${entries.length} bahan',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                ),
              ),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
        ],
        const SizedBox(height: AppConstants.spaceMd),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _showManualWasteForm = !_showManualWasteForm;
            if (_showManualWasteForm) {
              _clearSelectedWasteItem();
            }
          }),
          icon: Icon(
            _showManualWasteForm
                ? Icons.expand_less_rounded
                : Icons.add_rounded,
          ),
          label: const Text('Catat makanan di luar pantry'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AppConstants.minTouchTarget),
          ),
        ),
        if (_showManualWasteForm) ...[
          const SizedBox(height: AppConstants.spaceMd),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Catat sisa makanan',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              TextField(
                controller: _wasteNameController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_wasteNameError != null) {
                    setState(() => _wasteNameError = null);
                  }
                },
                decoration: InputDecoration(
                  labelStyle: AppTheme.inputLabelStyle(colors),
                  hintStyle: AppTheme.inputHintStyle(theme),
                  labelText: 'Nama makanan / bahan',
                  hintText: 'Contoh: Nasi putih, Sawi putih',
                  errorText: _wasteNameError,
                  prefixIcon: const Icon(Icons.inventory_2_outlined),
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _wasteQtyController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                      ],
                      onChanged: (_) {
                        if (_wasteQtyError != null) {
                          setState(() => _wasteQtyError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelStyle: AppTheme.inputLabelStyle(colors),
                        hintStyle: AppTheme.inputHintStyle(theme),
                        labelText: 'Jumlah',
                        hintText: '150',
                        errorText: _wasteQtyError,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_wasteUnit),
                      initialValue: _wasteUnit,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelStyle: AppTheme.inputLabelStyle(colors),
                        labelText: 'Satuan',
                      ),
                      items: [
                        for (final unit in units)
                          DropdownMenuItem<String>(
                            value: unit,
                            child: Text(unit),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _wasteUnit = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceSm),
              TextField(
                controller: _wasteLossController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(9),
                ],
                onSubmitted: (_) => _submitWaste(),
                decoration: InputDecoration(
                  labelStyle: AppTheme.inputLabelStyle(colors),
                  hintStyle: AppTheme.inputHintStyle(theme),
                  labelText: 'Estimasi kerugian (opsional)',
                  prefixText: 'Rp ',
                  hintText: '5000',
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              FilledButton.icon(
                onPressed: _submitWaste,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Catat Sisa Makanan'),
              ),
            ],
          ),
        ],
        if (widget.onOpenWasteForm != null) ...[
          const SizedBox(height: AppConstants.spaceSm),
          OutlinedButton.icon(
            onPressed: widget.onOpenWasteForm,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: Text(
              'Buka Halaman Sisa Makanan',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWasteItem(int index, ThemeData theme, ColorScheme colors) {
    final item = widget.pantryEntries[index];
    final summary = _pantryStockSummary(item.name);
    final selected = index == _selectedWasteIndex;
    final subtitle = summary.hasStock
        ? '${_formatQty(summary.totalQty)} ${summary.unit}'
              '${item.basePrice > 0 ? ' · ${formatRupiah(item.basePrice)}' : ''}'
        : item.basePrice > 0
        ? formatRupiah(item.basePrice)
        : 'Harga belum tersedia';

    final parsedQty = selected
        ? QuantityRules.parse(_pantryQtyController.text)
        : null;
    final step = summary.hasStock ? QuantityRules.step(summary.unit) : 1.0;
    final allowsDecimal =
        !summary.hasStock || QuantityRules.allowsDecimal(summary.unit);
    final isValid =
        selected &&
        (summary.hasStock
            ? QuantityRules.isValid(
                summary.unit,
                parsedQty,
                maximum: summary.maxQty,
              )
            : (parsedQty != null && parsedQty.isFinite && parsedQty > 0));
    final estimatedLoss = !isValid || parsedQty == null || item.basePrice <= 0
        ? 0
        : summary.hasStock && summary.totalQty > 0
        ? (item.basePrice * (parsedQty / summary.totalQty)).round().clamp(
            0,
            item.basePrice,
          )
        : item.basePrice;
    final errorMessage =
        _pantryQtyError ??
        (selected && _pantryQtyController.text.isNotEmpty && !isValid
            ? (summary.hasStock &&
                      parsedQty != null &&
                      parsedQty > summary.maxQty
                  ? 'Maksimal ${_formatQty(summary.maxQty)} ${summary.unit}'
                  : QuantityRules.hint(summary.unit))
            : null);

    return Material(
      color: selected ? colors.surfaceContainerLow : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: selected,
            child: InkWell(
              onTap: () {
                FocusScope.of(context).unfocus();
                _selectWasteItem(index);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    AssetImageWithFallback(
                      assetPath: summary.imageAsset,
                      width: 40,
                      height: 40,
                      fallbackIcon: Icons.inventory_2_outlined,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusDefault,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: colors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (selected)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: parsedQty == null || parsedQty <= step
                            ? null
                            : () {
                                final dec =
                                    ((parsedQty - step) * 1000).round() / 1000;
                                final next = dec < step ? step : dec;
                                setState(() {
                                  _pantryQtyController.text = _formatQty(next);
                                  _pantryQtyError = null;
                                });
                              },
                        tooltip: 'Kurangi jumlah',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(
                            AppConstants.minTouchTarget,
                            AppConstants.minTouchTarget,
                          ),
                        ),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: TextField(
                          controller: _pantryQtyController,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: allowsDecimal,
                          ),
                          inputFormatters: [
                            if (summary.hasStock)
                              QuantityRules.formatter(summary.unit)
                            else
                              FilteringTextInputFormatter.allow(
                                RegExp('[0-9.,]'),
                              ),
                          ],
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            suffixText: summary.unit,
                          ),
                          onChanged: (_) => setState(() {
                            _pantryQtyError = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spaceSm),
                      IconButton.outlined(
                        onPressed:
                            summary.hasStock &&
                                parsedQty != null &&
                                parsedQty >= summary.maxQty
                            ? null
                            : () {
                                final base = parsedQty ?? 0;
                                final inc =
                                    ((base + step) * 1000).round() / 1000;
                                final next =
                                    summary.hasStock && inc > summary.maxQty
                                    ? summary.maxQty
                                    : inc;
                                setState(() {
                                  _pantryQtyController.text = _formatQty(next);
                                  _pantryQtyError = null;
                                });
                              },
                        tooltip: 'Tambah jumlah',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(
                            AppConstants.minTouchTarget,
                            AppConstants.minTouchTarget,
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  if (summary.hasStock) ...[
                    const SizedBox(height: AppConstants.spaceXs),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          errorMessage ??
                              'Maksimal ${_formatQty(summary.maxQty)} '
                                  '${summary.unit}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: errorMessage != null
                                ? colors.error
                                : colors.onSurfaceVariant,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _pantryQtyController.text = _formatQty(
                                summary.maxQty,
                              );
                              _pantryQtyError = null;
                            });
                          },
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Buang semua'),
                        ),
                      ],
                    ),
                  ] else if (errorMessage != null) ...[
                    const SizedBox(height: AppConstants.spaceXs),
                    Text(
                      errorMessage,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppConstants.spaceSm),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Estimasi kerugian',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            item.basePrice > 0
                                ? formatRupiah(estimatedLoss)
                                : 'Harga belum tersedia',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed: isValid
                            ? () => _submitInlinePantryWaste(item, summary)
                            : null,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Catat'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(
                            0,
                            AppConstants.minTouchTarget,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> showQuickLogSheet(
  BuildContext context, {
  required ExternalMealLogCallback onLogExternalMeal,
  required void Function(String itemName, String portion, int estimatedLoss)
  onLogWaste,
  required VoidCallback onNoWaste,
  int initialTab = 0,
  List<PantryItem> pantryItems = const [],
  List<({String name, int basePrice})> pantryEntries = const [],
  List<({String name, int cost})> recentExternalMeals = const [],
  bool hasWasteToday = false,
  String? replacingPlannedMealId,
  String? replacingMealName,
  VoidCallback? onOpenWasteForm,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (modalContext) => QuickLogSheet(
      initialTab: initialTab,
      pantryItems: pantryItems,
      pantryEntries: pantryEntries,
      recentExternalMeals: recentExternalMeals,
      hasWasteToday: hasWasteToday,
      replacingPlannedMealId: replacingPlannedMealId,
      replacingMealName: replacingMealName,
      onLogExternalMeal: (name, cost, {replacedPlannedMealId}) {
        Navigator.of(modalContext).pop();
        onLogExternalMeal(
          name,
          cost,
          replacedPlannedMealId: replacedPlannedMealId,
        );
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
