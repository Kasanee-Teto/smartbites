// Owner: Gilbert | FR-14, FR-15, FR-16, FR-17

import 'dart:math' as math;

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/quantity_rules.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/widgets/grocery_item_tile.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:flutter/material.dart';

class GroceryScreen extends StatefulWidget {
  const GroceryScreen({
    super.key,
    this.items = const [],
    this.catalog = const [],
    this.weeklyBudget = AppConstants.defaultWeeklyBudget,
    this.spentThisWeek,
    this.onToggleItem,
    this.onAddItem,
    this.onUpdateItem,
    this.onDeleteItem,
    this.onClearChecked,
    this.onConfirmCheckout,
    this.pantryView,
  });
  final List<GroceryItem> items;
  final List<GroceryItem> catalog;
  final int weeklyBudget;
  final int? spentThisWeek;
  final ValueChanged<String>? onToggleItem;
  final ValueChanged<GroceryItem>? onAddItem;
  final ValueChanged<GroceryItem>? onUpdateItem;
  final ValueChanged<String>? onDeleteItem;
  final VoidCallback? onClearChecked;
  final Future<void> Function(List<GroceryItem> checked)? onConfirmCheckout;
  final Widget? pantryView;
  @override
  State<GroceryScreen> createState() => _GroceryScreenState();
}

class _GroceryScreenState extends State<GroceryScreen> {
  int _tab = 0;
  int _sessionSpent = 0;
  bool _committing = false;
  String _query = '';
  bool _cartOnly = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<GroceryItem> get _products {
    final active = {for (final item in widget.items) item.id: item};
    final catalogIds = widget.catalog.map((item) => item.id).toSet();
    return [
      for (final item in widget.items)
        if (!catalogIds.contains(item.id)) item,
      for (final item in widget.catalog)
        active[item.id] ?? item.copyWith(isChecked: false),
    ];
  }

  int get _spent => widget.spentThisWeek ?? _sessionSpent;
  int get _available => math.max(0, widget.weeklyBudget - _spent);
  List<GroceryItem> get _selected =>
      widget.items.where((i) => i.isChecked).toList();
  int get _selectedTotal => _selected.fold<int>(0, (sum, i) => sum + i.price);
  bool get _unknown => _selected.any((i) => i.price <= 0);
  bool get _canBuy =>
      !_committing &&
      (widget.onConfirmCheckout != null || widget.onClearChecked != null) &&
      _selected.isNotEmpty &&
      !_unknown &&
      _selectedTotal <= _available;
  bool _canSelect(GroceryItem i) =>
      i.isChecked ||
      (!_unknown && i.price > 0 && _selectedTotal + i.price <= _available);
  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  void _toggle(GroceryItem i) {
    if (!_canSelect(i)) {
      _message('Dana tidak mencukupi atau harga belum tersedia.');
      return;
    }
    if (widget.items.any((item) => item.id == i.id)) {
      widget.onToggleItem?.call(i.id);
    } else {
      widget.onAddItem?.call(i.copyWith(isChecked: true));
    }
  }

  void _changePacks(GroceryItem item, int count) {
    if (count < 1) {
      _toggle(item);
      return;
    }
    if (count > 99) return;
    final updated = item.withPackCount(count);
    if (updated.price > item.price &&
        _selectedTotal - item.price + updated.price > _available) {
      _message('Dana tidak mencukupi untuk menambah jumlah.');
      return;
    }
    widget.onUpdateItem?.call(updated);
  }

  Future<void> _editPrice(GroceryItem item) async {
    final controller = TextEditingController(
      text: item.price > 0 ? '${item.price}' : '',
    );
    final form = GlobalKey<FormState>();
    try {
      final route = DialogRoute<int>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Harga ${item.name}'),
          content: Form(
            key: form,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total harga (Rp)'),
              validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                  ? 'Masukkan harga yang valid'
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(context, int.parse(controller.text));
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      );
      final price = await Navigator.of(
        context,
        rootNavigator: true,
      ).push(route);
      await route.completed;
      if (mounted && price != null) {
        widget.onUpdateItem?.call(item.copyWith(price: price));
      }
    } finally {
      controller.dispose();
    }
  }

  Future<void> _buy() async {
    if (!_canBuy) return;
    final amount = _selectedTotal;
    final selected = List<GroceryItem>.from(_selected);
    setState(() => _committing = true);
    try {
      if (widget.onConfirmCheckout != null) {
        await widget.onConfirmCheckout!(selected);
      } else {
        widget.onClearChecked!.call();
        if (mounted && widget.spentThisWeek == null) {
          setState(() => _sessionSpent += amount);
        }
      }
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _committing = false);
      });
    }
  }

  Future<void> _add() async {
    final name = TextEditingController();
    final price = TextEditingController();
    final quantity = TextEditingController(text: '1');
    final form = GlobalKey<FormState>();

    var selectedUnit = 'pcs';

    bool isWholeEgg(String value) {
      final normalized = value.trim().toLowerCase().replaceAll(
        RegExp(r'\s+'),
        ' ',
      );

      return RegExp(
        r'^telur(?:\s+(ayam|bebek|puyuh|itik|kampung|negeri|ras|asin|organik|omega|omega-3))*$',
      ).hasMatch(normalized);
    }

    try {
      final route = DialogRoute<GroceryItem>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final theme = Theme.of(dialogContext);
            final c = theme.colorScheme;

            final requiresWholeEgg = isWholeEgg(name.text);

            final effectiveUnit = requiresWholeEgg ? 'butir' : selectedUnit;

            final allowsDecimal = QuantityRules.allowsDecimal(effectiveUnit);

            return AlertDialog(
              scrollable: true,
              title: const Text('Tambah bahan'),
              content: Form(
                key: form,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: name,
                      maxLength: 50,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Nama bahan',
                        hintText: 'Contoh: Telur ayam',
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          if (isWholeEgg(value)) {
                            selectedUnit = 'butir';
                          }
                        });
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Masukkan nama bahan';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: AppConstants.spaceSm),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: quantity,

                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,

                            keyboardType: TextInputType.numberWithOptions(
                              decimal: allowsDecimal,
                            ),

                            inputFormatters: [
                              QuantityRules.formatter(effectiveUnit),
                            ],

                            decoration: InputDecoration(
                              labelText: 'Jumlah',
                              hintText: allowsDecimal ? '0,5' : '1',
                              errorMaxLines: 3,
                            ),

                            validator: (value) {
                              final raw = value?.trim() ?? '';

                              if (raw.isEmpty) {
                                return 'Isi jumlah';
                              }

                              final pattern =
                                  QuantityRules.isFractional(effectiveUnit)
                                  ? RegExp(r'^\d+([.,][05])?$')
                                  : QuantityRules.isMetric(effectiveUnit)
                                  ? RegExp(r'^\d+([.,]\d{1,3})?$')
                                  : RegExp(r'^\d+$');

                              final amount = QuantityRules.parse(raw);

                              if (!pattern.hasMatch(raw) ||
                                  !QuantityRules.isValid(
                                    effectiveUnit,
                                    amount,
                                  )) {
                                return QuantityRules.hint(effectiveUnit);
                              }

                              return null;
                            },
                          ),
                        ),

                        const SizedBox(width: AppConstants.spaceSm),

                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(effectiveUnit),

                            initialValue: effectiveUnit,
                            isExpanded: true,

                            decoration: InputDecoration(
                              labelText: 'Satuan',
                              suffixIcon: requiresWholeEgg
                                  ? const Icon(Icons.lock_outline, size: 16)
                                  : null,
                            ),

                            items: QuantityRules.selectableUnits
                                .map(
                                  (unit) => DropdownMenuItem<String>(
                                    value: unit,
                                    child: Text(unit),
                                  ),
                                )
                                .toList(),

                            onChanged: requiresWholeEgg
                                ? null
                                : (value) {
                                    if (value == null) return;

                                    setDialogState(() {
                                      selectedUnit = value;
                                    });

                                    form.currentState?.validate();
                                  },

                            validator: (value) {
                              if (value == null ||
                                  !QuantityRules.selectableUnits.contains(
                                    value,
                                  )) {
                                return 'Pilih satuan';
                              }

                              return null;
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppConstants.spaceSm),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          allowsDecimal
                              ? Icons.scale_outlined
                              : Icons.info_outline_rounded,
                          size: 16,
                          color: c.onSurfaceVariant,
                        ),

                        const SizedBox(width: AppConstants.spaceXs),

                        Expanded(
                          child: Text(
                            QuantityRules.hint(effectiveUnit),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppConstants.spaceMd),

                    TextFormField(
                      controller: price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Total harga (Rp)',
                        hintText: 'Contoh: 15000',
                      ),
                      validator: (value) {
                        final amount = int.tryParse(value ?? '');

                        if (amount == null || amount <= 0) {
                          return 'Masukkan harga yang valid';
                        }

                        return null;
                      },
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),

                FilledButton(
                  onPressed: () {
                    if (!(form.currentState?.validate() ?? false)) {
                      return;
                    }

                    final amount = QuantityRules.parse(quantity.text);

                    final finalUnit = isWholeEgg(name.text)
                        ? 'butir'
                        : selectedUnit;

                    if (amount == null ||
                        !QuantityRules.isValid(finalUnit, amount)) {
                      return;
                    }

                    Navigator.pop(
                      ctx,
                      GroceryItem(
                        id: 'g_${DateTime.now().microsecondsSinceEpoch}',
                        name: name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
                        quantity: amount,
                        unit: finalUnit,
                        price: int.parse(price.text),
                      ),
                    );
                  },
                  child: const Text('Tambah'),
                ),
              ],
            );
          },
        ),
      );

      final item = await Navigator.of(context, rootNavigator: true).push(route);

      await route.completed;

      if (mounted && item != null) {
        widget.onAddItem?.call(item);

        setState(() {
          _cartOnly = false;
          _query = '';
          _searchController.clear();
        });
      }
    } finally {
      name.dispose();
      price.dispose();
      quantity.dispose();
    }
  }

  Widget _budget(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final over = _selectedTotal > _available;
    final progress = widget.weeklyBudget > 0
        ? ((_spent + _selectedTotal) / widget.weeklyBudget).clamp(0.0, 1.0)
        : 1.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: over ? c.errorContainer : c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: over ? c.error : c.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            spacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: over ? c.onErrorContainer : c.primary,
                    size: 20,
                  ),
                  const SizedBox(width: AppConstants.spaceSm),
                  Flexible(
                    child: Text(
                      'Sisa anggaran mingguan',
                      style: t.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              Text(
                formatRupiah(_available),
                style: t.textTheme.titleLarge?.copyWith(
                  color: over ? c.onErrorContainer : c.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm + 4),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(AppConstants.radiusDefault),
            color: over ? c.error : c.primary,
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            'Dipilih: ${formatRupiah(_selectedTotal)}  •  Sisa setelah belanja: ${formatRupiah(math.max(0, _available - _selectedTotal))}',
            style: t.textTheme.bodySmall,
          ),
          if (over || _unknown) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              over
                  ? 'Dana tidak mencukupi. Kurangi pilihan belanja.'
                  : 'Lengkapi harga bahan sebelum membeli.',
              style: t.textTheme.bodySmall?.copyWith(color: c.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: c.surfaceContainerLowest,
          border: Border(top: BorderSide(color: c.outlineVariant)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total belanja dipilih',
                    style: t.textTheme.labelLarge,
                  ),
                ),
                Text(
                  formatRupiah(_selectedTotal),
                  style: t.textTheme.titleLarge?.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (widget.onConfirmCheckout != null ||
                widget.onClearChecked != null) ...[
              const SizedBox(height: AppConstants.spaceSm + 2),
              FilledButton.icon(
                onPressed: _canBuy ? _buy : null,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.shopping_bag_outlined),
                label: Text(
                  'Konfirmasi belanja (${_selected.length})',
                  style: t.textTheme.labelLarge?.copyWith(
                    color: _canBuy ? c.onPrimary : c.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _shopping(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final products = _products
        .where(
          (item) =>
              (!_cartOnly || item.isChecked) &&
              item.name.toLowerCase().contains(_query),
        )
        .toList();
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final columns = scale > 1.5
                  ? 1
                  : (constraints.maxWidth / 180).floor().clamp(1, 4);
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _budget(context),
                          const SizedBox(height: AppConstants.spaceMd),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Daftar belanja',
                                  style: t.textTheme.titleLarge,
                                ),
                              ),
                              if (widget.onAddItem != null)
                                OutlinedButton.icon(
                                  onPressed: _add,
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(
                                    'Tambah',
                                    style: t.textTheme.labelLarge?.copyWith(
                                      color: c.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spaceXs),
                          Text(
                            '${_products.length} bahan • ${_selected.length} dipilih',
                            style: t.textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppConstants.spaceSm + 4),
                          TextField(
                            controller: _searchController,
                            style: t.textTheme.bodyMedium,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search_rounded),
                              hintText: 'Cari bahan belanja',
                              hintStyle: t.textTheme.bodyMedium?.copyWith(
                                color: c.onSurfaceVariant,
                              ),
                              isDense: true,
                              suffixIcon: _query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Hapus pencarian',
                                      onPressed: () => setState(() {
                                        _query = '';
                                        _searchController.clear();
                                      }),
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                            ),
                            onChanged: (value) => setState(
                              () => _query = value.trim().toLowerCase(),
                            ),
                          ),
                          const SizedBox(height: AppConstants.spaceSm),
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                label: Text(
                                  'Semua bahan',
                                  style: t.textTheme.labelMedium?.copyWith(
                                    color: !_cartOnly
                                        ? c.onPrimary
                                        : c.onSurface,
                                  ),
                                ),
                                selected: !_cartOnly,
                                selectedColor: c.primary,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _cartOnly = false),
                              ),
                              ChoiceChip(
                                label: Text(
                                  'Keranjang (${_selected.length})',
                                  style: t.textTheme.labelMedium?.copyWith(
                                    color: _cartOnly
                                        ? c.onPrimary
                                        : c.onSurface,
                                  ),
                                ),
                                selected: _cartOnly,
                                selectedColor: c.primary,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _cartOnly = true),
                              ),
                            ],
                          ),
                          if (products.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: Text('Tidak ada bahan yang cocok'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final i = products[index];
                        return GroceryItemTile(
                          key: ValueKey(i.id),
                          item: i,
                          canSelect: _canSelect(i),
                          onToggle:
                              (widget.onToggleItem == null &&
                                      widget.onAddItem == null) ||
                                  _committing
                              ? null
                              : () => _toggle(i),
                          onDismissed:
                              widget.onDeleteItem == null ||
                                  widget.catalog.any((item) => item.id == i.id)
                              ? null
                              : () => widget.onDeleteItem!(i.id),
                          onPackChanged:
                              widget.onUpdateItem == null || !i.isChecked
                              ? null
                              : (count) => _changePacks(i, count),
                          onEditPrice:
                              widget.onUpdateItem == null ||
                                  !widget.items.any((item) => item.id == i.id)
                              ? null
                              : () => _editPrice(i),
                        );
                      }, childCount: products.length),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 200 + 100 * scale,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        _summary(context),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('Daftar belanja'),
                icon: Icon(Icons.shopping_basket_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text('Pantry / Stok'),
                icon: Icon(Icons.kitchen_outlined),
              ),
            ],
            selected: {_tab},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
      ),
      Expanded(
        child: IndexedStack(
          index: _tab,
          children: [
            _shopping(context),
            widget.pantryView ?? const PantryScreen(),
          ],
        ),
      ),
    ],
  );
}
