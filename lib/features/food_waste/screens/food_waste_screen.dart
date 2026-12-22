// Owner: Edbert | FR: FR-24, FR-25, FR-33, FR-34
// Design: stitch_smartbites_meal_budget_planner/smartbites_air_food_waste/code.html

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/quantity_rules.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/status_badge.dart';
import 'package:budget_bites/features/food_waste/models/waste_record.dart';
import 'package:budget_bites/features/food_waste/widgets/waste_item_tile.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class _Suggestion {
  const _Suggestion(this.name, this.fullPrice, {this.pantryItem});

  final String name;
  final int? fullPrice;
  final PantryItem? pantryItem;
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
    this.onAddPantryQuantityRecord,
    this.onManagePantry,
    this.onScan,
    this.now,
  });

  static const List<String> reasonOptions = [
    'Basi / Busuk',
    'Beli Kebanyakan',
    'Sisa Piring',
    'Lupa Diolah',
    'Lainnya',
  ];

  final List<WasteRecord> records;
  final ValueChanged<WasteRecord>? onAddRecord;
  final ValueChanged<String>? onDeleteRecord;
  final void Function(WasteRecord, String)? onAddPantryRecord;
  final VoidCallback? onManagePantry;
  final Future<void> Function(
    WasteRecord record,
    String pantryItemId,
    double quantity,
  )?
  onAddPantryQuantityRecord;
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

  final _mealPriceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _otherReasonController = TextEditingController();
  final _portionController = TextEditingController(text: '0.5');
  double? get _portion =>
      double.tryParse(_portionController.text.trim().replaceAll(',', '.'));
  bool get _validPortion {
    final value = _portion;
    return value != null &&
        value.isFinite &&
        value > 0 &&
        value <= AppConstants.maxMealServings;
  }

  void _setPortion(double value) {
    setState(() {
      _portionController.text = _number(value);
      _updateEstimate();
    });
  }

  String _reason = '';
  int? _fullPrice;
  String? _nameError;
  String? _quantityError;
  String? _selectedPantryId;
  bool _manualPrice = false;
  bool _saving = false;
  bool _fromPantry = true;

  DateTime get _now => widget.now ?? DateTime.now();
  PantryItem? get _selectedPantry => widget.pantryItems
      .where((item) => item.id == _selectedPantryId)
      .firstOrNull;
  double? get _quantity =>
      double.tryParse(_quantityController.text.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _mealPriceController.dispose();
    _otherReasonController.dispose();
    _portionController.dispose();
    super.dispose();
  }

  List<_Suggestion> _suggestions() {
    if (_fromPantry) {
      return [
        for (final item in widget.pantryItems)
          if (_maxQuantity(item) > 0 || item.id == _selectedPantryId)
            _Suggestion(item.name, item.price, pantryItem: item),
      ];
    }
    final seen = <String>{};
    return [
      for (final meal in widget.recentMeals)
        if (seen.add(meal.name)) _Suggestion(meal.name, meal.price),
    ].take(8).toList();
  }

  void _updateEstimate() {
    if (_manualPrice) return;
    final item = _selectedPantry;
    final quantity = _quantity;
    if (_fromPantry) {
      _priceController.text =
          item != null &&
              quantity != null &&
              quantity.isFinite &&
              quantity > 0 &&
              _validQuantity(item, quantity) &&
              item.unitPrice > 0
          ? (item.price * quantity / item.quantity).round().toString()
          : '';
    } else {
      final full = _fullPrice;
      _priceController.text = full == null || !_validPortion
          ? ''
          : (full * _portion!).round().toString();
    }
  }

  void _selectSuggestion(_Suggestion suggestion) {
    setState(() {
      _nameController.text = suggestion.name;
      _nameError = null;
      _quantityError = null;
      _fullPrice = suggestion.fullPrice;
      _mealPriceController.text = suggestion.fullPrice?.toString() ?? '';
      _selectedPantryId = suggestion.pantryItem?.id;
      _quantityController.text = suggestion.pantryItem == null
          ? ''
          : _number(
              _maxQuantity(suggestion.pantryItem!) < 1
                  ? _maxQuantity(suggestion.pantryItem!)
                  : 1,
            );
      _manualPrice = false;
      _updateEstimate();
    });
  }

  void _resetForm() {
    _nameController.clear();
    _priceController.clear();
    _quantityController.clear();
    _otherReasonController.clear();
    _portionController.text = '0.5';
    _reason = '';
    _fullPrice = null;
    _mealPriceController.clear();
    _nameError = null;
    _quantityError = null;
    _selectedPantryId = null;
    _manualPrice = false;
  }

  Future<void> _submit() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final item = _selectedPantry;
    final quantity = _quantity;
    if (name.isEmpty || (_fromPantry && item == null)) {
      setState(
        () => _nameError = _fromPantry
            ? 'Pilih bahan pantry'
            : 'Nama item wajib diisi',
      );
      return;
    }
    if (_fromPantry && !_validQuantity(item!, quantity)) {
      setState(
        () => _quantityError = _wholeUnit(item.unit)
            ? 'Gunakan bilangan bulat sesuai stok tersedia'
            : 'Jumlah harus lebih dari nol dan sesuai stok',
      );
      return;
    }

    if (_fromPantry && widget.onAddPantryQuantityRecord == null) return;
    if (!_fromPantry && (!_validPortion || widget.onAddRecord == null)) return;
    final reason =
        _reason == 'Lainnya' && _otherReasonController.text.trim().isNotEmpty
        ? _otherReasonController.text.trim()
        : _reason;
    final record = WasteRecord(
      id: 'wr_${DateTime.now().microsecondsSinceEpoch}',
      itemName: name,
      portion: _fromPantry
          ? '${_quantityController.text.trim()} ${item!.unit}'
          : '${_number(_portion!)} porsi',
      reason: reason,
      estimatedLoss: int.tryParse(_priceController.text) ?? 0,
      date: _now,
    );
    setState(() => _saving = true);
    try {
      if (_fromPantry) {
        await widget.onAddPantryQuantityRecord!(record, item!.id, quantity!);
      } else {
        widget.onAddRecord!(record);
      }
      if (!mounted) return;
      setState(_resetForm);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Makanan terbuang berhasil dicatat')),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mencatat makanan terbuang')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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

  String _number(num value) => value
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');

  Widget _panel(ThemeData theme, List<Widget> children) => Material(
    color: theme.colorScheme.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      side: BorderSide(color: theme.colorScheme.outlineVariant),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _valueRow(String label, String value, {Color? color}) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
      const SizedBox(width: AppConstants.spaceSm),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600, color: color),
        ),
      ),
    ],
  );

  Widget _sourceCard(
    ThemeData theme,
    bool pantry,
    IconData icon,
    String label,
  ) {
    final c = theme.colorScheme;
    final selected = _fromPantry == pantry;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? c.primaryContainer : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            side: BorderSide(color: selected ? c.primary : c.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _saving
                ? null
                : () => setState(() {
                    if (_fromPantry != pantry) {
                      _resetForm();
                      _fromPantry = pantry;
                    }
                  }),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppConstants.spaceMd + AppConstants.spaceXs,
                horizontal: AppConstants.spaceSm,
              ),
              child: Column(
                children: [
                  Icon(
                    icon,
                    color: selected ? c.onPrimaryContainer : c.primary,
                  ),
                  const SizedBox(
                    height: AppConstants.spaceSm + AppConstants.spaceXs,
                  ),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? c.onPrimaryContainer : c.onSurface,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

  bool _wholeUnit(String unit) => !QuantityRules.allowsDecimal(unit);

  double _maxQuantity(PantryItem item) =>
      QuantityRules.maximum(item.unit, item.quantity);

  bool _validQuantity(PantryItem item, double? quantity) =>
      QuantityRules.isValid(item.unit, quantity, maximum: _maxQuantity(item));

  double _quantityStep(PantryItem item) => QuantityRules.step(item.unit);

  void _setQuantity(double value) {
    final item = _selectedPantry;
    if (item == null || !value.isFinite) return;
    final bounded = value.clamp(0, _maxQuantity(item)).toDouble();
    final normalized = _wholeUnit(item.unit)
        ? bounded.floorToDouble()
        : bounded;
    setState(() {
      _quantityController.text = _number(normalized);
      _quantityError = null;
      _updateEstimate();
    });
  }

  Widget _buildForm(ThemeData theme) {
    final c = theme.colorScheme;
    final item = _selectedPantry;
    final quantity = _quantity ?? 0;
    final validQuantity = item != null && _validQuantity(item, quantity);
    final suggestions = _suggestions();
    final loss = int.tryParse(_priceController.text) ?? 0;
    final connected = _fromPantry
        ? widget.onAddPantryQuantityRecord != null
        : widget.onAddRecord != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _withGaps([
        Text(
          'Catat makanan terbuang',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          'Pilih sumber makanan yang ingin dicatat',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: c.onSurfaceVariant,
          ),
        ),
        Row(
          children: [
            _sourceCard(
              theme,
              true,
              Icons.inventory_2_outlined,
              'Bahan pantry',
            ),
            const SizedBox(width: AppConstants.spaceSm + AppConstants.spaceXs),
            _sourceCard(
              theme,
              false,
              Icons.restaurant_outlined,
              'Makanan siap saji',
            ),
          ],
        ),
        if (_fromPantry) ...[
          Text('Nama bahan', style: theme.textTheme.labelLarge),
          DropdownButtonFormField<String>(
            key: ValueKey(item?.id),
            initialValue: item?.id,
            isExpanded: true,
            decoration: InputDecoration(
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: c.onSurfaceVariant.withAlpha(180),
              ),
              hintText: 'Pilih bahan pantry',
              errorText: _nameError,
            ),
            items: [
              for (final suggestion in suggestions)
                DropdownMenuItem(
                  value: suggestion.pantryItem!.id,
                  child: Text(suggestion.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _saving
                ? null
                : (id) {
                    if (id != null) {
                      _selectSuggestion(
                        suggestions.firstWhere((s) => s.pantryItem!.id == id),
                      );
                    }
                  },
          ),
          if (suggestions.isEmpty)
            const Text('Belum ada bahan pantry tersedia'),
          if (item != null) ...[
            _panel(theme, [
              _valueRow(
                'Stok tersedia',
                '${_number(item.quantity)} ${item.unit}',
                color: c.primary,
              ),
              const SizedBox(
                height: AppConstants.spaceSm + AppConstants.spaceXs,
              ),
              _valueRow('Nilai stok', formatRupiah(item.price)),
            ]),
            Text('Jumlah terbuang', style: theme.textTheme.labelLarge),
            Row(
              children: [
                IconButton.outlined(
                  onPressed: _saving || !quantity.isFinite || quantity <= 0
                      ? null
                      : () => _setQuantity(quantity - _quantityStep(item)),
                  icon: const Icon(Icons.remove),
                  tooltip: 'Kurangi jumlah',
                ),
                const SizedBox(width: AppConstants.spaceSm),
                Expanded(
                  child: TextField(
                    controller: _quantityController,
                    enabled: !_saving,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: !_wholeUnit(item.unit),
                    ),
                    inputFormatters: [QuantityRules.formatter(item.unit)],
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(suffixText: item.unit),
                    onChanged: (_) => setState(() {
                      _quantityError = null;
                      _updateEstimate();
                    }),
                  ),
                ),
                const SizedBox(width: AppConstants.spaceSm),
                IconButton.outlined(
                  onPressed:
                      _saving ||
                          !quantity.isFinite ||
                          quantity >= _maxQuantity(item)
                      ? null
                      : () => _setQuantity(quantity + _quantityStep(item)),
                  icon: const Icon(Icons.add),
                  tooltip: 'Tambah jumlah',
                ),
              ],
            ),
            if (_quantityError != null ||
                (_quantityController.text.isNotEmpty && !validQuantity))
              Text(
                _quantityError ?? 'Masukkan jumlah yang valid sesuai stok',
                style: theme.textTheme.bodySmall?.copyWith(color: c.error),
              ),
            if (_wholeUnit(item.unit) && item.quantity != _maxQuantity(item))
              Text(
                'Stok mengandung pecahan (Koreksi stok di Pantry sebelum membuang semuanya)',
                style: theme.textTheme.bodySmall?.copyWith(color: c.error),
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Maksimal ${_number(_maxQuantity(item))} ${item.unit}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _saving || _maxQuantity(item) != item.quantity
                      ? null
                      : () => _setQuantity(item.quantity),
                  child: const Text('Buang semua'),
                ),
              ],
            ),
          ],
        ] else ...[
          Text('Nama makanan', style: theme.textTheme.labelLarge),
          TextField(
            controller: _nameController,
            enabled: !_saving,
            decoration: InputDecoration(
              hintText: 'Contoh: Nasi ayam',
              errorText: _nameError,
            ),
            onChanged: (_) => setState(() {
              _nameError = null;
              _fullPrice = null;
              _mealPriceController.clear();
              _updateEstimate();
            }),
          ),
          TextField(
            controller: _mealPriceController,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            decoration: const InputDecoration(
              labelText: 'Harga satu porsi',
              prefixText: 'Rp ',
            ),
            onChanged: (value) {
              _fullPrice = int.tryParse(value);
              setState(_updateEstimate);
            },
          ),
          Text('Porsi terbuang', style: theme.textTheme.labelLarge),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Kurangi porsi',
                onPressed:
                    _saving ||
                        !_validPortion ||
                        _portion! <= AppConstants.minMealServings
                    ? null
                    : () => _setPortion(
                        (_portion! - AppConstants.minMealServings).clamp(
                          AppConstants.minMealServings,
                          AppConstants.maxMealServings,
                        ),
                      ),
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              Expanded(
                child: TextField(
                  controller: _portionController,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                      (oldValue, newValue) =>
                          RegExp(r'^\d{0,2}([.,]\d{0,3})?$')
                              .hasMatch(newValue.text)
                          ? newValue
                          : oldValue,
                    ),
                  ],
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                  decoration: const InputDecoration(suffixText: 'porsi'),
                  onChanged: (_) => setState(_updateEstimate),
                ),
              ),
              const SizedBox(width: AppConstants.spaceSm),
              IconButton.outlined(
                tooltip: 'Tambah porsi',
                onPressed:
                    _saving || (_portion ?? 0) >= AppConstants.maxMealServings
                    ? null
                    : () => _setPortion(
                        ((_portion ?? 0) + AppConstants.minMealServings).clamp(
                          AppConstants.minMealServings,
                          AppConstants.maxMealServings,
                        ),
                      ),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text(
            _validPortion
                ? 'Contoh: 0.5, 1, atau 2 porsi'
                : 'Masukkan porsi lebih dari 0 hingga ${_number(AppConstants.maxMealServings)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: _validPortion ? c.onSurfaceVariant : c.error,
            ),
          ),
        ],
        _panel(theme, [
          Text(
            'Estimasi kerugian',
            style: theme.textTheme.labelLarge?.copyWith(
              color: c.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            formatRupiah(loss),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              'Sesuaikan estimasi secara manual',
              style: theme.textTheme.bodyMedium,
            ),
            value: _manualPrice,
            onChanged: _saving
                ? null
                : (value) => setState(() {
                    _manualPrice = value ?? false;
                    _updateEstimate();
                  }),
          ),
          if (_manualPrice)
            TextField(
              controller: _priceController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                labelText: 'Estimasi kerugian',
              ),
              onChanged: (_) => setState(() {}),
            ),
          if (_fromPantry && item != null) ...[
            const Divider(height: AppConstants.spaceLg + AppConstants.spaceXs),
            _valueRow(
              'Stok setelah pencatatan',
              validQuantity
                  ? '${_number(item.quantity - quantity)} ${item.unit}'
                  : '—',
              color: c.primary,
            ),
          ],
        ]),
        Text('Alasan terbuang', style: theme.textTheme.labelLarge),
        Wrap(
          spacing: AppConstants.spaceSm,
          runSpacing: AppConstants.spaceXs,
          children: [
            for (final reason in FoodWasteScreen.reasonOptions)
              ChoiceChip(
                label: Text(reason),
                selectedColor: c.primaryContainer,
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  color: _reason == reason
                      ? c.onPrimaryContainer
                      : c.onSurfaceVariant,
                ),
                selected: _reason == reason,
                onSelected: _saving
                    ? null
                    : (selected) =>
                          setState(() => _reason = selected ? reason : ''),
              ),
          ],
        ),
        if (_reason == 'Lainnya')
          TextField(
            controller: _otherReasonController,
            enabled: !_saving,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Alasan lainnya'),
          ),
        FilledButton.icon(
          onPressed:
              _saving ||
                  !connected ||
                  (_fromPantry && !validQuantity) ||
                  (!_fromPantry &&
                      (_nameController.text.trim().isEmpty || !_validPortion))
              ? null
              : _submit,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppConstants.minTouchTarget),
            shape: const StadiumBorder(),
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: const Icon(Icons.add),
          label: Text(_saving ? 'Menyimpan...' : 'Catat Makanan Terbuang'),
        ),
      ]),
    );
  }

  Widget _buildSummaryCard(ThemeData theme) {
    final now = _now;
    final hasWasteToday = widget.records.any(
      (r) =>
          r.date.year == now.year &&
          r.date.month == now.month &&
          r.date.day == now.day,
    );
    return _panel(theme, [
      Row(
        children: [
          Icon(
            Icons.trending_down_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppConstants.spaceSm),
          Expanded(
            child: Text(
              'Kerugian bulan ini',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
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
      Text(
        formatRupiah(_monthlyLoss()),
        style: theme.textTheme.headlineMedium?.copyWith(
          color: theme.colorScheme.error,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: AppConstants.spaceSm),
      FilledButton.tonalIcon(
        onPressed: widget.noWasteMarked || hasWasteToday
            ? null
            : widget.onMarkNoWaste,
        icon: const Icon(Icons.check),
        label: const Text('Tidak ada yang terbuang hari ini'),
      ),
    ]);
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
                        size: AppConstants.spaceXl,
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
        final summary = _buildSummaryCard(theme);
        final history = _buildHistory(theme);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceMd,
            AppConstants.spaceMd,
            AppConstants.spaceMd,
            AppConstants.spaceLg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.maxContentWidth,
              ),
              child: isCompact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _withGaps([summary, form, history]),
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
                            children: _withGaps([summary, history]),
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
