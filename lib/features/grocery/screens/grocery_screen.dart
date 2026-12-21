// Owner: Gilbert | FR-14, FR-15, FR-16, FR-17
import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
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
  int get _available => (widget.weeklyBudget - _spent).clamp(0, 1 << 62);
  List<GroceryItem> get _selected =>
      widget.items.where((i) => i.isChecked).toList();
  int get _selectedTotal => _selected.fold<int>(0, (sum, i) => sum + i.price);
  bool get _unknown => _selected.any((i) => i.price <= 0);
  bool get _canBuy =>
      !_committing &&
      widget.onClearChecked != null &&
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

  void _buy() {
    if (!_canBuy) return;
    final amount = _selectedTotal;
    setState(() => _committing = true);
    try {
      widget.onClearChecked!.call();
      if (mounted && widget.spentThisWeek == null) {
        setState(() => _sessionSpent += amount);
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
    final unit = TextEditingController(text: 'pcs');
    final form = GlobalKey<FormState>();
    try {
      final route = DialogRoute<GroceryItem>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: const Text('Tambah bahan'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  maxLength: 50,
                  decoration: const InputDecoration(labelText: 'Nama bahan'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Masukkan nama bahan'
                      : null,
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: quantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Jumlah'),
                        validator: (v) {
                          final amount = double.tryParse(
                            (v ?? '').replaceAll(',', '.'),
                          );
                          return amount == null ||
                                  !amount.isFinite ||
                                  amount <= 0
                              ? 'Jumlah tidak valid'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: TextFormField(
                        controller: unit,
                        decoration: const InputDecoration(labelText: 'Satuan'),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Isi satuan' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total harga (Rp)',
                  ),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                      ? 'Masukkan harga yang valid'
                      : null,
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
                if (form.currentState!.validate()) {
                  Navigator.pop(
                    ctx,
                    GroceryItem(
                      id: 'g_${DateTime.now().microsecondsSinceEpoch}',
                      name: name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
                      quantity: double.parse(
                        quantity.text.replaceAll(',', '.'),
                      ),
                      unit: unit.text.trim(),
                      price: int.parse(price.text),
                    ),
                  );
                }
              },
              child: const Text('Tambah'),
            ),
          ],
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
      unit.dispose();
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
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(AppConstants.radiusDefault),
            color: over ? c.error : c.primary,
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            'Dipilih: ${formatRupiah(_selectedTotal)}  •  Sisa setelah belanja: ${formatRupiah((_available - _selectedTotal).clamp(0, 1 << 62))}',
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
            if (widget.onClearChecked != null) ...[
              const SizedBox(height: 10),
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
                          const SizedBox(height: 12),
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
