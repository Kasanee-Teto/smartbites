// Owner: Gilbert | FR-14, FR-15, FR-16, FR-17
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/features/grocery/models/grocery_item.dart';
import 'package:budget_bites/features/grocery/widgets/grocery_item_tile.dart';
import 'package:budget_bites/features/pantry/screens/pantry_screen.dart';
import 'package:flutter/material.dart';

class GroceryScreen extends StatefulWidget {
  const GroceryScreen({
    super.key,
    this.items = const [],
    this.weeklyBudget = 300000,
    this.spentThisWeek,
    this.onToggleItem,
    this.onAddItem,
    this.onDeleteItem,
    this.onClearChecked,
    this.pantryView,
  });
  final List<GroceryItem> items;
  final int weeklyBudget;
  final int? spentThisWeek;
  final ValueChanged<String>? onToggleItem;
  final ValueChanged<GroceryItem>? onAddItem;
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
  int get _spent => widget.spentThisWeek ?? _sessionSpent;
  int get _available =>
      (widget.weeklyBudget - _spent).clamp(0, 1 << 62);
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
    widget.onToggleItem?.call(i.id);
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
    final form = GlobalKey<FormState>();
    try {
      final item = await showDialog<GroceryItem>(
        context: context,
        builder: (ctx) => AlertDialog(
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
                      name: name.text.trim(),
                      quantity: 1,
                      unit: 'pcs',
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
      if (mounted && item != null) widget.onAddItem?.call(item);
    } finally {
      name.dispose();
      price.dispose();
    }
  }

  Widget _budget(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final over = _selectedTotal > _available;
    final progress = widget.weeklyBudget > 0
        ? ((_spent + _selectedTotal) / widget.weeklyBudget)
              .clamp(0.0, 1.0)
        : 1.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: over ? c.errorContainer : c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: over ? c.error : c.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: over ? c.onErrorContainer : c.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sisa anggaran mingguan',
                  style: t.textTheme.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formatRupiah(_available),
            style: t.textTheme.headlineSmall?.copyWith(
              color: over ? c.onErrorContainer : c.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            color: over ? c.error : c.primary,
          ),
          const SizedBox(height: 8),
          Text(
            'Dipilih: ${formatRupiah(_selectedTotal)}  •  Sisa setelah belanja: ${formatRupiah((_available - _selectedTotal).clamp(0, 1 << 62))}',
            style: t.textTheme.bodySmall,
          ),
          if (over || _unknown) ...[
            const SizedBox(height: 8),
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
                label: Text('Konfirmasi belanja (${_selected.length})'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _shopping(BuildContext context) {
    final t = Theme.of(context);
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
                          const SizedBox(height: 16),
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
                                  label: const Text('Tambah'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.items.length} bahan • ${_selected.length} dipilih',
                            style: t.textTheme.bodySmall,
                          ),
                          if (widget.items.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: Text('Belum ada bahan belanja'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final i = widget.items[index];
                        return GroceryItemTile(
                          key: ValueKey(i.id),
                          item: i,
                          canSelect: _canSelect(i),
                          onToggle: widget.onToggleItem == null || _committing
                              ? null
                              : () => _toggle(i),
                          onDismissed: widget.onDeleteItem == null
                              ? null
                              : () => widget.onDeleteItem!(i.id),
                        );
                      }, childCount: widget.items.length),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 190 + 90 * scale,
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
