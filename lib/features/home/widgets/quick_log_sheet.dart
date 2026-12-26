// Owner: Louis | FR: FR-30, FR-33, FR-34, FR-35 (PRD v1.2 — Option B Quick Log)
// Modal bottom sheet khusus 2 aksi di luar layar utama:
// 1. Catat Jajan / Makan di Luar (custom-first + chip isi cepat & nominal)
// 2. Catat Sisa Makanan (metrik Jumlah + Satuan, estimasi Rp fleksibel,
//    serta daftar pantry searchable dari PR #16)

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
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

  // State tab 1: Sisa Makanan (metrik + pantry searchable)
  final _wasteSearchController = TextEditingController();
  final _wasteNameController = TextEditingController();
  final _wasteQtyController = TextEditingController();
  final _wasteLossController = TextEditingController();
  final GlobalKey _wasteFormKey = GlobalKey();
  int? _selectedWasteIndex;
  bool _showAllWasteItems = false;
  String _wasteQuery = '';
  String _wasteUnit = 'porsi';
  String? _selectedPantryName;
  double _selectedPantryTotalQty = 0;
  int _selectedPantryBasePrice = 0;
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

  void _prefillWasteFromPantry(({String name, int basePrice}) entry) {
    final key = entry.name.trim().toLowerCase();
    final matchingBatches = widget.pantryItems.where(
      (stock) =>
          stock.quantity.isFinite &&
          stock.quantity > 0 &&
          stock.name.trim().toLowerCase() == key,
    );
    final firstBatch = matchingBatches.firstOrNull;
    final unit = firstBatch?.unit.trim() ?? '';
    final totalQty = matchingBatches
        .where((stock) => stock.unit.trim().toLowerCase() == unit.toLowerCase())
        .fold<double>(0, (sum, stock) => sum + stock.quantity);

    setState(() {
      _selectedPantryName = entry.name;
      _selectedPantryTotalQty = totalQty;
      _selectedPantryBasePrice = entry.basePrice;
      _wasteNameController.text = entry.name;
      _wasteUnit = unit.isEmpty ? 'porsi' : unit;
      _wasteNameError = null;
      _wasteQtyError = null;
      if (totalQty > 0) {
        _wasteQtyController.text = _formatQty(totalQty);
        _wasteLossController.text = entry.basePrice > 0
            ? entry.basePrice.toString()
            : '';
      } else {
        _wasteQtyController.clear();
      }
      _selectedWasteIndex = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final formContext = _wasteFormKey.currentContext;
      if (formContext != null) {
        Scrollable.ensureVisible(
          formContext,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onWasteQtyChanged(String value) {
    setState(() {
      _wasteQtyError = null;
      final qty = _parseQty(value);
      if (qty != null &&
          _selectedPantryName != null &&
          _selectedPantryTotalQty > 0 &&
          _selectedPantryBasePrice > 0) {
        final estimated =
            (_selectedPantryBasePrice * (qty / _selectedPantryTotalQty))
                .round()
                .clamp(0, 999999999);
        _wasteLossController.text = estimated > 0 ? estimated.toString() : '';
      }
    });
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
            'Pilih bahan, lalu jumlah yang terbuang.',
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
                _selectedWasteIndex = null;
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
                _selectedWasteIndex = null;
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
        Column(
          key: _wasteFormKey,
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
              onChanged: (value) {
                setState(() {
                  _wasteNameError = null;
                  if (_selectedPantryName != null &&
                      value.trim().toLowerCase() !=
                          _selectedPantryName!.trim().toLowerCase()) {
                    _selectedPantryName = null;
                    _selectedPantryTotalQty = 0;
                    _selectedPantryBasePrice = 0;
                  }
                });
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
                    onChanged: _onWasteQtyChanged,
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
    final photo =
        widget.pantryItems
            .where(
              (stock) =>
                  stock.quantity > 0 &&
                  stock.name.trim().toLowerCase() ==
                      item.name.trim().toLowerCase() &&
                  stock.imageAsset.isNotEmpty,
            )
            .firstOrNull
            ?.imageAsset ??
        '';
    final selected = index == _selectedWasteIndex;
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
                setState(() => _selectedWasteIndex = selected ? null : index);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    AssetImageWithFallback(
                      assetPath: photo,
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
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final scale =
                          MediaQuery.textScalerOf(context).scale(14) / 14;
                      final columns = (constraints.maxWidth / (88 * scale))
                          .floor()
                          .clamp(1, 3);
                      final width =
                          (constraints.maxWidth - (columns - 1) * 8) / columns;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final portion in [
                            (label: 'Sedikit', fraction: .25),
                            (label: 'Setengah', fraction: .5),
                            (label: 'Semua', fraction: 1.0),
                          ])
                            SizedBox(
                              width: width,
                              child: FilledButton.tonal(
                                onPressed: () => widget.onLogWaste(
                                  item.name,
                                  portion.label,
                                  (item.basePrice * portion.fraction).round(),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      colors.surfaceContainerHighest,
                                  foregroundColor: colors.primary,
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        portion.label,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(color: colors.primary),
                                      ),
                                      Text(
                                        item.basePrice > 0
                                            ? formatRupiah(
                                                (item.basePrice *
                                                        portion.fraction)
                                                    .round(),
                                              )
                                            : '${(portion.fraction * 100).round()}%',
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _prefillWasteFromPantry(item),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Atur jumlah'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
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
