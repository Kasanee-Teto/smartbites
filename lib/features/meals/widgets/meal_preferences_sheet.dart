// Owner: Jessica, Edbert | Draft preferences applied only on Save.

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/features/meals/models/meal.dart';
import 'package:budget_bites/features/meals/models/meal_preferences.dart';
import 'package:flutter/material.dart';

/// Komponen pilihan alergen bersama untuk Profil dan Preferensi Makan (CONS-01, FR-27).
class AllergenChipGroup extends StatelessWidget {
  const AllergenChipGroup({
    required this.selected,
    required this.onToggle,
    this.options = mealAllergenOptions,
    super.key,
  });

  final List<String> options;
  final Iterable<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedSet = selected.toSet();
    final allOptions = {...options, ...selectedSet};

    return Wrap(
      spacing: AppConstants.spaceSm,
      runSpacing: AppConstants.spaceSm,
      children: [
        for (final option in allOptions)
          FilterChip(
            label: Text(option),
            selected: selectedSet.contains(option),
            selectedColor: colorScheme.errorContainer,
            checkmarkColor: colorScheme.onErrorContainer,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selectedSet.contains(option)
                  ? colorScheme.onErrorContainer
                  : colorScheme.onSurface,
            ),
            onSelected: (_) => onToggle(option),
          ),
      ],
    );
  }
}

class MealPreferencesSheet extends StatefulWidget {
  const MealPreferencesSheet({
    required this.allergies,
    required this.preferences,
    required this.onSave,
    super.key,
  });
  final List<String> allergies;
  final MealPreferences preferences;
  final void Function(List<String> allergies, MealPreferences preferences)
  onSave;

  @override
  State<MealPreferencesSheet> createState() => _MealPreferencesSheetState();
}

class _MealPreferencesSheetState extends State<MealPreferencesSheet> {
  final _form = GlobalKey<FormState>();
  late final Set<String> _allergies = widget.allergies.toSet();
  late MealDiet? _diet = widget.preferences.diet;
  late final _price = TextEditingController(
    text: widget.preferences.maxPrice?.toString() ?? '',
  );
  late final _minutes = TextEditingController(
    text: widget.preferences.maxCookMinutes?.toString() ?? '',
  );

  @override
  void dispose() {
    _price.dispose();
    _minutes.dispose();
    super.dispose();
  }

  String? _validate(String? text, int maximum) {
    if (text == null || text.trim().isEmpty) return null;
    final value = int.tryParse(text.trim());
    if (value == null || value < 0 || value > maximum) {
      return 'Isi angka bulat 0 sampai $maximum, tanpa titik atau koma';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(right: 20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Preferensi makan',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Tutup tanpa menyimpan',
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Alergi & bahan yang dihindari',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih semua bahan yang ingin kamu hindari',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                AllergenChipGroup(
                  selected: _allergies,
                  onToggle: (label) => setState(() {
                    if (!_allergies.add(label)) {
                      _allergies.remove(label);
                    }
                  }),
                ),
                const SizedBox(height: 24),
                Text('Pilihan makanan', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Pilih satu pola makan yang paling sesuai',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final diet in <MealDiet?>[null, ...MealDiet.values])
                      _DietChip(
                        label: diet?.label ?? 'Tanpa preferensi',
                        icon: diet == null
                            ? Icons.restaurant_menu_rounded
                            : diet.label.toLowerCase() == 'vegan'
                            ? Icons.eco_rounded
                            : Icons.spa_rounded,
                        selected: _diet == diet,
                        onSelected: (_) => setState(() => _diet = diet),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Anggaran & waktu', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Anggaran maksimal per porsi',
                    labelStyle: TextStyle(fontSize: 14),
                    prefixText: 'Rp ',
                    helperText: 'Opsional (Kosongkan untuk tanpa batas)',
                    errorMaxLines: 3,
                    helperMaxLines: 2,
                  ),
                  validator: (text) => _validate(text, 10000000),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _minutes,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Waktu masak maksimal',
                    labelStyle: TextStyle(fontSize: 14),
                    suffixText: 'menit',
                    helperText: 'Opsional (Menu beli dihitung 0 menit masak)',
                    errorMaxLines: 3,
                    helperMaxLines: 2,
                  ),
                  validator: (text) => _validate(text, 1440),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    widget.onSave(
                      _allergies.toList(),
                      MealPreferences(
                        diet: _diet,
                        maxPrice: int.tryParse(_price.text.trim()),
                        maxCookMinutes: int.tryParse(_minutes.text.trim()),
                      ),
                    );
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Simpan preferensi'),
                ),
                const SizedBox(height: 5),
                TextButton(
                  onPressed: () => setState(() {
                    _allergies.clear();
                    _diet = null;
                    _price.clear();
                    _minutes.clear();
                  }),
                  child: const Text('Atur ulang pilihan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DietChip extends StatelessWidget {
  const _DietChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;
    return ChoiceChip(
      label: Text(label),
      avatar: Icon(icon, size: 20, color: foreground),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      backgroundColor: colors.surfaceContainerLowest,
      selectedColor: colors.primaryContainer,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: foreground,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
        width: selected ? 1.5 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
  }
}
