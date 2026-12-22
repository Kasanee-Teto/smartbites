// Owner: Gilbert | FR-18..FR-21
import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/theme/editorial_theme.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/widgets/asset_image.dart';
import 'package:budget_bites/features/pantry/logic/pantry_expiry.dart';
import 'package:budget_bites/features/pantry/models/pantry_item.dart';
import 'package:budget_bites/features/pantry/widgets/discard_item_sheet.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_item_tile.dart';
import 'package:budget_bites/features/pantry/widgets/pantry_priority_card.dart';
import 'package:flutter/material.dart';

typedef PantryRecipeSuggestion = ({
  String name,
  String imageAsset,
  double coverage,
  VoidCallback onOpen,
});

typedef PantryDiscardCallback = Future<void> Function(
  PantryItem item, {
  required bool buyAgain,
});

class PantryScreen extends StatefulWidget {
  const PantryScreen({
    super.key,
    this.items = const [],
    this.today,
    this.suggestions = const [],
    this.onOpenWaste,
    this.onDiscardItem,
    this.initialExpiryFilter = PantryExpiryFilter.all,
    this.onScan,
  });

  final List<PantryItem> items;
  final DateTime? today;
  final List<PantryRecipeSuggestion> suggestions;
  final VoidCallback? onOpenWaste;

  final PantryDiscardCallback? onDiscardItem;
  final PantryExpiryFilter initialExpiryFilter;
  final VoidCallback? onScan;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  static const String _allCategoriesValue = '__all__';

  final _search = TextEditingController();
  final GlobalKey _storedIngredientsKey = GlobalKey();

  String? _category;
  bool _sortByName = false;
  bool _isDiscarding = false;

  late PantryExpiryFilter _expiryFilter = widget.initialExpiryFilter;

  @override
  void initState() {
    super.initState();
    if (widget.initialExpiryFilter != PantryExpiryFilter.all) {
      _scrollToStoredIngredients();
    }
  }

  void _scrollToStoredIngredients() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _storedIngredientsKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // ==========================================================
  // DISCARD INGREDIENT
  // ==========================================================

  Future<void> _confirmDiscard(PantryItem item) async {
    final handler = widget.onDiscardItem;

    if (handler == null || _isDiscarding) return;

    final today = widget.today ?? DateTime.now();

    if (!isPantryItemExpired(item, today)) return;

    setState(() => _isDiscarding = true);

    try {
      final buyAgain = await DiscardItemSheet.show(context, item);

      // Null means user cancelled.
      if (buyAgain == null || !mounted) return;

      await handler(item, buyAgain: buyAgain);
    } on Object catch (error, stackTrace) {
      debugPrint('Failed to discard pantry item: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bahan tidak dapat dibuang. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _isDiscarding = false);
    }
  }

  // ==========================================================
  // MAIN SCREEN
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final colors = EditorialTheme.of(context);
    final theme = colors.theme;
    final c = theme.colorScheme;

    final today = widget.today ?? DateTime.now();

    final stock = stockedPantryItems(widget.items);

    final usableStock = usablePantryItems(stock, today);

    final expiredStock = expiredPantryItems(stock, today);

    final expiringSoonStock = expiringSoonPantryItems(stock, today);

    final categoryCounts = <String, int>{};
    for (final item in stock) {
      categoryCounts.update(
        item.category,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }

    final selectedCategory = categoryCounts.containsKey(_category)
        ? _category
        : null;

    final query = _search.text.trim().toLowerCase();

    final visible =
        stock.where((item) {
          final matchesCategory =
              selectedCategory == null || item.category == selectedCategory;

          final matchesSearch = item.name.toLowerCase().contains(query);

          final matchesExpiry = matchesPantryExpiryFilter(
            item,
            today,
            _expiryFilter,
          );

          return matchesCategory && matchesSearch && matchesExpiry;
        }).toList()..sort(
          (a, b) => _sortByName
              ? a.name.compareTo(b.name)
              : a.expiryDate.compareTo(b.expiryDate),
        );

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            ((constraints.maxWidth - 32) / (145 * scale.clamp(1.0, 2.0)))
                .floor()
                .clamp(1, 4);

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Search and sort
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _search,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Cari bahan pantry',
                              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                color: c.onSurfaceVariant,
                              ),
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Hapus pencarian',
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () {
                                        setState(_search.clear);
                                      },
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(width: AppConstants.spaceSm),

                        PopupMenuButton<bool>(
                          tooltip: 'Urutkan bahan',
                          icon: const Icon(Icons.tune_rounded),
                          color: colors.surface,
                          onSelected: (value) {
                            setState(() {
                              _sortByName = value;
                            });
                          },
                          itemBuilder: (_) => [
                            CheckedPopupMenuItem(
                              value: false,
                              checked: !_sortByName,
                              child: const Text('kadaluarsa terdekat'),
                            ),
                            CheckedPopupMenuItem(
                              value: true,
                              checked: _sortByName,
                              child: const Text('Nama bahan'),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    if (widget.onScan != null) ...[
                      OutlinedButton.icon(
                        onPressed: widget.onScan,
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Pindai bahan'),
                      ),
                      const SizedBox(height: 12),
                    ],

                    PantryPriorityCard(items: stock, today: today),
                    if (expiredStock.isNotEmpty) ...[
                      const SizedBox(height: AppConstants.spaceMd),
                      _buildExpiredWarning(colors, expiredStock),
                    ],
                    const SizedBox(height: AppConstants.spaceMd),
                    _buildWasteReduction(colors, usableStock),
                    if (widget.onOpenWaste != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: widget.onOpenWaste,
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Catat sisa makanan'),
                      ),
                    ],

                    const SizedBox(height: AppConstants.spaceLg),

                    Row(
                      key: _storedIngredientsKey,
                      children: [
                        Expanded(
                          child: Text(
                            'Bahan tersimpan',
                            style: colors.heading(),
                          ),
                        ),

                        Text(
                          visible.length == stock.length
                              ? '${stock.length} bahan'
                              : '${visible.length} dari ${stock.length} bahan',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    _buildExpiryFilters(
                      colors,
                      total: stock.length,
                      fresh: usableStock.length - expiringSoonStock.length,
                      expiringSoon: expiringSoonStock.length,
                      expired: expiredStock.length,
                      categoryCounts: categoryCounts,
                      selectedCategory: selectedCategory,
                    ),
                  ],
                ),
              ),
            ),

            if (visible.isEmpty)
              SliverToBoxAdapter(
                child: _buildEmptyState(colors, isStockEmpty: stock.isEmpty),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                sliver: SliverList.builder(
                  itemCount: (visible.length + columns - 1) ~/ columns,
                  itemBuilder: (context, row) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var column = 0; column < columns; column++) ...[
                            if (column != 0)
                              const SizedBox(width: AppConstants.spaceMd),

                            Expanded(
                              child: _buildGridItem(
                                visible,
                                row * columns + column,
                                today,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // INVENTORY GRID ITEM
  // ==========================================================

  Widget _buildGridItem(List<PantryItem> items, int index, DateTime today) {
    if (index >= items.length) {
      return const SizedBox.shrink();
    }

    final item = items[index];
    final isExpired = isPantryItemExpired(item, today);

    return PantryItemTile(
      key: ValueKey(item.id),
      item: item,
      today: today,
      onDiscard: isExpired && !_isDiscarding && widget.onDiscardItem != null
          ? () => _confirmDiscard(item)
          : null,
    );
  }

  // ==========================================================
  // EXPIRED INGREDIENT WARNING
  // ==========================================================

  Widget _buildExpiredWarning(
    EditorialTheme colors,
    List<PantryItem> expiredItems,
  ) {
    final theme = colors.theme;
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final warningColor = isDark
        ? const Color(0xFFDDBB72)
        : const Color(0xFF967024);

    final warningBackground = isDark
        ? const Color(0xFF40351F)
        : const Color(0xFFF1EAD5);

    final knownLoss = expiredItems
        .where((item) => item.unitPrice > 0)
        .fold<int>(0, (total, item) => total + item.price);

    final hasUnknownPrice = expiredItems.any((item) => item.unitPrice <= 0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: colors.soft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: warningBackground,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: warningColor,
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bahan kadaluarsa',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),

                    const SizedBox(height: AppConstants.spaceXs),

                    Text(
                      '${expiredItems.length} bahan perlu diperiksa',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: warningColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.sage,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: colors.green,
                    size: 20,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Potensi kerugian',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: AppConstants.spaceXs),

                      Text(
                        formatRupiah(knownLoss),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),

                      if (hasUnknownPrice) ...[
                        const SizedBox(height: AppConstants.spaceXs),

                        Text(
                          'Belum mencakup bahan tanpa harga',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppConstants.spaceMd),

          FilledButton(
            onPressed: () {
              setState(() {
                _expiryFilter = PantryExpiryFilter.expired;
                _category = null;
                _search.clear();
              });
              _scrollToStoredIngredients();
            },
            style: FilledButton.styleFrom(
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              minimumSize: const Size(double.infinity, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              textStyle: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
            child: const Row(
              children: [
                SizedBox(width: 18),
                Expanded(
                  child: Text('Kelola bahan', textAlign: TextAlign.center),
                ),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // EXPIRATION FILTERS
  // ==========================================================

  Widget _buildCategoryFilterButton(
    EditorialTheme colors, {
    required Map<String, int> categoryCounts,
    required String? selectedCategory,
    required int total,
  }) {
    final theme = colors.theme;
    final c = theme.colorScheme;
    final hasCategoryFilter = selectedCategory != null;
    final sortedCategories = categoryCounts.keys.toList()..sort();

    return PopupMenuButton<String>(
      tooltip: 'Filter kategori',
      color: colors.surface,
      onSelected: (value) {
        setState(() {
          _category = value == _allCategoriesValue ? null : value;
        });
      },
      itemBuilder: (_) => [
        CheckedPopupMenuItem<String>(
          value: _allCategoriesValue,
          checked: !hasCategoryFilter,
          child: Text('Semua kategori ($total)'),
        ),
        if (sortedCategories.isNotEmpty) const PopupMenuDivider(),
        for (final category in sortedCategories)
          CheckedPopupMenuItem<String>(
            value: category,
            checked: selectedCategory == category,
            child: Text('$category (${categoryCounts[category]})'),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        padding: EdgeInsets.symmetric(
          horizontal: hasCategoryFilter ? 10 : 8,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: hasCategoryFilter ? c.primary : colors.soft,
          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
          border: Border.all(
            color: hasCategoryFilter ? c.primary : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune_rounded,
              size: 16,
              color: hasCategoryFilter ? c.onPrimary : colors.ink,
            ),
            if (hasCategoryFilter) ...[
              const SizedBox(width: 4),
              Text(
                selectedCategory,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: c.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_drop_down, size: 18, color: c.onPrimary),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExpiryFilters(
    EditorialTheme colors, {
    required int total,
    required int fresh,
    required int expiringSoon,
    required int expired,
    required Map<String, int> categoryCounts,
    required String? selectedCategory,
  }) {
    final theme = colors.theme;
    final c = theme.colorScheme;

    final filters = [
      (value: PantryExpiryFilter.all, label: 'Semua', count: total),
      (value: PantryExpiryFilter.fresh, label: 'Segar', count: fresh),
      (
        value: PantryExpiryFilter.expiringSoon,
        label: 'Mendekati kadaluwarsa',
        count: expiringSoon,
      ),
      (value: PantryExpiryFilter.expired, label: 'Kadaluwarsa', count: expired),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (categoryCounts.isNotEmpty) ...[
            _buildCategoryFilterButton(
              colors,
              categoryCounts: categoryCounts,
              selectedCategory: selectedCategory,
              total: total,
            ),
            const SizedBox(width: AppConstants.spaceSm),
          ],
          for (final filter in filters) ...[
            ChoiceChip(
              selected: _expiryFilter == filter.value,
              showCheckmark: false,
              selectedColor: filter.value == PantryExpiryFilter.expired
                  ? c.error
                  : colors.green,
              backgroundColor: colors.soft,
              side: BorderSide(color: colors.border),
              label: Text(
                '${filter.label} (${filter.count})',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: _expiryFilter == filter.value
                      ? filter.value == PantryExpiryFilter.expired
                            ? c.onError
                            : c.onPrimary
                      : colors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onSelected: (_) {
                setState(() {
                  _expiryFilter = filter.value;
                });
              },
            ),

            const SizedBox(width: AppConstants.spaceSm),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // EMPTY STATE
  // ==========================================================

  Widget _buildEmptyState(EditorialTheme colors, {required bool isStockEmpty}) {
    final theme = colors.theme;

    final isExpiredFilter = _expiryFilter == PantryExpiryFilter.expired;

    return Padding(
      padding: const EdgeInsets.all(AppConstants.spaceXl),
      child: Column(
        children: [
          Icon(
            isExpiredFilter && !isStockEmpty
                ? Icons.check_circle_outline_rounded
                : Icons.kitchen_outlined,
            size: 44,
            color: colors.muted,
          ),

          const SizedBox(height: 12),

          Text(
            isStockEmpty
                ? 'Pantry kosong'
                : isExpiredFilter
                ? 'Tidak ada bahan kadaluarsa ditemukan'
                : 'Bahan tidak ditemukan',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),

          const SizedBox(height: 6),

          Text(
            isStockEmpty
                ? 'Bahan dari belanja akan muncul di sini.'
                : isExpiredFilter
                ? 'Tidak ada bahan kadaluarsa '
                      'yang cocok dengan filter'
                : 'Coba kata kunci atau filter lain',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
          ),

          if (!isStockEmpty) ...[
            const SizedBox(height: 12),

            TextButton(
              onPressed: () {
                setState(() {
                  _search.clear();
                  _category = null;
                  _expiryFilter = PantryExpiryFilter.all;
                });
              },
              child: const Text('Reset filter'),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // COOK FROM PANTRY
  // ==========================================================

  Widget _buildWasteReduction(
    EditorialTheme colors,
    List<PantryItem> usableStock,
  ) {
    final theme = colors.theme;

    // Suggestions must be calculated from usable stock
    // by the parent recipe recommendation logic.
    final suggestions =
        usableStock.isEmpty
              ? <PantryRecipeSuggestion>[]
              : widget.suggestions
                    .where((suggestion) => suggestion.coverage > 0)
                    .toList()
          ..sort((a, b) => b.coverage.compareTo(a.coverage));

    return Material(
      color: colors.soft,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(color: colors.border),
      ),
      child: ExpansionTile(
        // Remove unwanted horizontal lines.
        shape: const Border(),
        collapsedShape: const Border(),

        tilePadding: const EdgeInsets.symmetric(horizontal: 12),

        leading: Icon(Icons.eco_outlined, color: colors.green),

        iconColor: colors.green,
        collapsedIconColor: colors.green,

        title: Text(
          'Masak dari stok',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.green,
          ),
        ),

        subtitle: Text(
          suggestions.isEmpty
              ? 'Belum ada rekomendasi resep'
              : '${suggestions.length} saran resep '
                    'untuk mengurangi sisa',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.muted),
        ),

        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),

        children: [
          if (suggestions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Icon(
                    Icons.restaurant_menu_rounded,
                    size: 32,
                    color: colors.muted,
                  ),

                  const SizedBox(height: AppConstants.spaceSm),

                  Text(
                    usableStock.isEmpty
                        ? 'Tidak ada stok bahan yang '
                              'belum kadaluarsa'
                        : 'Belum ada resep yang cocok '
                              'dengan stok saat ini',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),

                  const SizedBox(height: AppConstants.spaceXs),

                  Text(
                    'Periksa pantry atau tambahkan '
                    'bahan baru melalui daftar belanja',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.muted,
                    ),
                  ),
                ],
              ),
            ),

          for (final suggestion in suggestions)
            ListTile(
              contentPadding: EdgeInsets.zero,

              leading: AssetImageWithFallback(
                assetPath: suggestion.imageAsset,
                width: 52,
                height: 52,
                fallbackIcon: Icons.restaurant_menu,
                borderRadius: BorderRadius.circular(10),
              ),

              title: Text(
                suggestion.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),

              subtitle: Text(
                '${(suggestion.coverage * 100).round()}% '
                'perkiraan kecocokan bahan',
              ),

              trailing: const Icon(Icons.chevron_right_rounded),

              onTap: suggestion.onOpen,
            ),
        ],
      ),
    );
  }
}
