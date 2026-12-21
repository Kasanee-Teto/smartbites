// Owner: Edbert | FR: FR-26, FR-27, FR-28

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/utils/formatters.dart';
import 'package:budget_bites/core/utils/responsive_breakpoints.dart';
import 'package:budget_bites/core/widgets/profile_avatar.dart';
import 'package:budget_bites/features/meals/widgets/meal_preferences_sheet.dart';
import 'package:budget_bites/features/profile/models/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.profile,
    super.key,
    this.onUpdateProfile,
    this.onResetData,
    this.onOpenAchievements,
  });

  static const int minBudget = 50000;

  static const int minWaterMl = AppConstants.minWaterTargetMl;
  static const int maxWaterMl = AppConstants.maxWaterTargetMl;
  static const int waterStepMl = 250;

  static const List<String> allergyOptions = [
    'Kacang',
    'Telur',
    'Kedelai',
    'Susu',
    'Seafood',
    'Gluten',
  ];

  static const List<String> preferenceOptions = [
    'Hemat',
    'Tinggi Protein',
    'Vegetarian',
    'Rendah Kalori',
  ];

  final UserProfile profile;
  final ValueChanged<UserProfile>? onUpdateProfile;
  final VoidCallback? onResetData;
  final VoidCallback? onOpenAchievements;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _budgetController;
  final FocusNode _budgetFocusNode = FocusNode();

  late double _waterTarget;

  String? _budgetError;

  int? get _enteredBudget {
    final digits = _budgetController.text.replaceAll(
      RegExp(r'\D'),
      '',
    );

    return int.tryParse(digits);
  }

  bool get _budgetChanged =>
      _enteredBudget != widget.profile.weeklyBudget;

  bool get _canSaveBudget =>
      widget.onUpdateProfile != null &&
      _enteredBudget != null &&
      _enteredBudget! >= ProfileScreen.minBudget &&
      _budgetChanged;

  @override
  void initState() {
    super.initState();

    _budgetController = TextEditingController(
      text: _formatBudget(widget.profile.weeklyBudget),
    );

    _syncWaterTarget();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.profile.weeklyBudget !=
        widget.profile.weeklyBudget) {
      _budgetController.text = _formatBudget(
        widget.profile.weeklyBudget,
      );

      _budgetError = null;
    }

    if (oldWidget.profile.waterTargetMl !=
        widget.profile.waterTargetMl) {
      _syncWaterTarget();
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    _budgetFocusNode.dispose();

    super.dispose();
  }

  void _syncWaterTarget() {
    _waterTarget = widget.profile.waterTargetMl
        .clamp(
          ProfileScreen.minWaterMl,
          ProfileScreen.maxWaterMl,
        )
        .toDouble();
  }

  String _formatBudget(int value) {
    return _RupiahInputFormatter.groupDigits(
      value.toString(),
    );
  }

  void _update(UserProfile updated) {
    widget.onUpdateProfile?.call(updated);
  }

  void _saveBudget() {
    final amount = _enteredBudget;

    if (amount == null ||
        amount < ProfileScreen.minBudget) {
      setState(() {
        _budgetError =
            'Anggaran minimal '
            '${formatRupiah(ProfileScreen.minBudget)}';
      });

      return;
    }

    if (widget.onUpdateProfile == null ||
        !_budgetChanged) {
      return;
    }

    _budgetFocusNode.unfocus();

    setState(() {
      _budgetError = null;
    });

    _update(
      widget.profile.copyWith(
        weeklyBudget: amount,
      ),
    );
  }

  void _onBudgetChanged(String value) {
    final amount = _enteredBudget;

    setState(() {
      _budgetError = value.isEmpty
          ? 'Masukkan anggaran mingguan'
          : amount == null
              ? 'Anggaran tidak valid'
              : amount < ProfileScreen.minBudget
                  ? 'Minimal ${formatRupiah(ProfileScreen.minBudget)}'
                  : null;
    });
  }

  Future<void> _editMealPreferences() {
    final profile = widget.profile;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MealPreferencesSheet(
        allergies: profile.allergies,
        preferences: profile.mealPreferences,
        onSave: (allergies, preferences) {
          _update(
            widget.profile.copyWith(
              allergies: allergies,
              mealPreferences: preferences,
            ),
          );
        },
      ),
    );
  }

  List<String> _toggled(
    List<String> source,
    String value, {
    required bool selected,
  }) {
    final others = source
        .where((item) => item != value)
        .toList();

    return selected
        ? [...others, value]
        : others;
  }

  Future<void> _confirmReset() async {
    final reset = widget.onResetData;

    if (reset == null) return;

    final colors = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.restart_alt_rounded,
          color: colors.error,
          size: 32,
        ),
        title: const Text('Reset data demo?'),
        content: const Text(
          'Semua catatan dan pengaturan akan '
          'dikembalikan ke data awal '
          'Tindakan ini akan menghapus perubahan '
          'yang telah kamu buat',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Reset data'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (confirmed == true) {
      reset();
    }
  }

  Widget _buildProfileHeader() {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: c.surface,
              shape: BoxShape.circle,
            ),
            child: ProfileAvatar(
              assetPath: widget.profile.avatarAsset,
              diameter: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengaturan',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(
                    color: c.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Sesuaikan SmartBites dengan '
                  'kebutuhan dan gaya hidupmu',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(
                    color: c.onPrimaryContainer
                        .withValues(alpha: 0.78),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetSettings() {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    final budgetPerDay =
        ((_enteredBudget ?? 0) / 7).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SettingHeading(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Budget mingguan',
          subtitle: 'Atur anggaran makan selama 7 hari',
        ),

        const SizedBox(height: 18),

        Text(
          'Jumlah anggaran',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: c.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 8),

        TextField(
          controller: _budgetController,
          focusNode: _budgetFocusNode,
          enabled: widget.onUpdateProfile != null,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: const [
            _RupiahInputFormatter(),
          ],
          onChanged: _onBudgetChanged,
          onSubmitted: (_) {
            if (_canSaveBudget) {
              _saveBudget();
            }
          },
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: c.primary,
          ),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle:
                theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: c.primary,
            ),
            hintText: '300.000',
            errorText: _budgetError,
            filled: true,
            fillColor: c.surfaceContainerLowest,
            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 18,
            ),
            suffixIcon: Icon(
              Icons.edit_outlined,
              size: 19,
              color: c.onSurfaceVariant,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: c.outlineVariant,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: c.outlineVariant,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: c.primary,
                width: 1.5,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: Text(
                'Rata-rata per hari',
                style: theme.textTheme.bodySmall
                    ?.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              formatRupiah(budgetPerDay),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(
                fontWeight: FontWeight.w700,
                color: c.primary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        FilledButton.icon(
          onPressed: _canSaveBudget
              ? _saveBudget
              : null,
          icon: const Icon(
            Icons.check_rounded,
            size: 19,
          ),
          label: Text(
            _budgetChanged
                ? 'Simpan anggaran'
                : 'Anggaran tersimpan',
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            disabledBackgroundColor:
                c.primaryContainer,
            disabledForegroundColor:
                c.onPrimaryContainer,
          ),
        ),
      ],
    );
  }

  Widget _buildWaterSettings() {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    final waterGlasses =
        (_waterTarget / 250).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SettingHeading(
          icon: Icons.water_drop_outlined,
          title: 'Target air harian',
          subtitle: 'Sesuaikan kebutuhan hidrasi',
        ),

        const SizedBox(height: 18),

        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${_waterTarget.round()}',
              style: theme.textTheme.headlineMedium
                  ?.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 5),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'ml',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
            const Spacer(),
            Text(
              '$waterGlasses gelas',
              style: theme.textTheme.labelMedium
                  ?.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            activeTrackColor: c.primary,
            inactiveTrackColor:
                c.surfaceContainerHighest,
            thumbColor: c.primary,
            overlayColor:
                c.primary.withValues(alpha: 0.10),
            thumbShape:
                const RoundSliderThumbShape(
              enabledThumbRadius: 9,
            ),
            overlayShape:
                const RoundSliderOverlayShape(
              overlayRadius: 18,
            ),
            activeTickMarkColor: Colors.transparent,
            inactiveTickMarkColor: Colors.transparent,
          ),
          child: Slider(
            value: _waterTarget,
            min: ProfileScreen.minWaterMl.toDouble(),
            max: ProfileScreen.maxWaterMl.toDouble(),
            divisions: (
              ProfileScreen.maxWaterMl -
              ProfileScreen.minWaterMl
            ) ~/ ProfileScreen.waterStepMl,
            label: '${_waterTarget.round()} ml',
            onChanged: widget.onUpdateProfile == null
                ? null
                : (value) {
                    setState(() {
                      _waterTarget = value;
                    });
                  },
            onChangeEnd: widget.onUpdateProfile == null
                ? null
                : (value) {
                    _update(
                      widget.profile.copyWith(
                        waterTargetMl: value.round(),
                      ),
                    );
                  },
          ),
        ),

        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${ProfileScreen.minWaterMl} ml',
              style: theme.textTheme.bodySmall
                  ?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
            Text(
              '${ProfileScreen.maxWaterMl} ml',
              style: theme.textTheme.bodySmall
                  ?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Text(
          'Catatan: setara sekitar $waterGlasses gelas '
          'berukuran 250 ml',
          style: theme.textTheme.bodySmall?.copyWith(
            color: c.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildAllergySettings() {
    final theme = Theme.of(context);
    final profile = widget.profile;

    final isDark =
        theme.brightness == Brightness.dark;

    final amber = isDark
        ? const Color(0xFFDDBB72)
        : const Color(0xFF967024);

    final amberBackground = isDark
        ? const Color(0xFF40351F)
        : const Color(0xFFF1EAD5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettingHeading(
          icon: Icons.health_and_safety_outlined,
          title: 'Alergi makanan',
          subtitle: 'Hindari bahan yang memicu alergi',
          iconColor: amber,
          iconBackground: amberBackground,
        ),

        const SizedBox(height: 16),

        _ChipGroup(
          options: ProfileScreen.allergyOptions,
          selected: profile.allergies,
          isAllergy: true,
          enabled: widget.onUpdateProfile != null,
          onToggle: (value) {
            _update(
              profile.copyWith(
                allergies: _toggled(
                  profile.allergies,
                  value,
                  selected:
                      !profile.allergies.contains(value),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFoodGoals() {
    final profile = widget.profile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SettingHeading(
          icon: Icons.favorite_border_rounded,
          title: 'Tujuan pola makan',
          subtitle: 'Personalisasi rekomendasi menu',
        ),

        const SizedBox(height: 16),

        _ChipGroup(
          options: ProfileScreen.preferenceOptions,
          selected: profile.preferences,
          enabled: widget.onUpdateProfile != null,
          onToggle: (value) {
            _update(
              profile.copyWith(
                preferences: _toggled(
                  profile.preferences,
                  value,
                  selected: !profile.preferences
                      .contains(value),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMealSettings() {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    final prefs = widget.profile.mealPreferences;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsTile(
          icon: Icons.tune_rounded,
          title: 'Pengaturan menu',
          subtitle: 'Diet, harga porsi, dan waktu masak',
          onTap: widget.onUpdateProfile == null
              ? null
              : _editMealPreferences,
        ),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              _SummaryRow(
                label: 'Pilihan makanan',
                value: prefs.diet?.label ?? 'Bebas',
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                label: 'Anggaran per porsi',
                value: prefs.maxPrice == null
                    ? 'Tanpa batas'
                    : formatRupiah(prefs.maxPrice!),
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                label: 'Waktu masak',
                value: prefs.maxCookMinutes == null
                    ? 'Tanpa batas'
                    : '${prefs.maxCookMinutes} menit',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAppSettings() {
    final c = Theme.of(context).colorScheme;

    return _SettingsCard(
      children: [
        _SettingsTile(
          icon: Icons.emoji_events_outlined,
          title: 'Pencapaian',
          subtitle: 'Lihat badge dan streak-mu',
          onTap: widget.onOpenAchievements,
        ),

        const _SettingsDivider(),

        _SettingsTile(
          icon: Icons.dark_mode_outlined,
          title: 'Mode gelap',
          subtitle: 'Sesuaikan tampilan aplikasi',
          trailing: Switch(
            value: widget.profile.darkMode,
            activeThumbColor: c.primary,
            activeTrackColor: c.primaryContainer,
            onChanged: widget.onUpdateProfile == null
                ? null
                : (value) {
                    _update(
                      widget.profile.copyWith(
                        darkMode: value,
                      ),
                    );
                  },
          ),
        ),
      ],
    );
  }

  Widget _buildDataSettings() {
    final c = Theme.of(context).colorScheme;

    return _SettingsCard(
      children: [
        _SettingsTile(
          icon: Icons.restart_alt_rounded,
          title: 'Reset data demo',
          subtitle: 'Kembalikan pengaturan awal',
          iconColor: c.error,
          iconBackground: c.errorContainer,
          titleColor: c.error,
          onTap: widget.onResetData == null
              ? null
              : _confirmReset,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final budgetSection = _SettingsSection(
      title: 'Anggaran & hidrasi',
      child: _SettingsCard(
        children: [
          _buildBudgetSettings(),
          const _SettingsDivider(),
          _buildWaterSettings(),
        ],
      ),
    );

    final foodSection = _SettingsSection(
      title: 'Kebutuhan makanan',
      child: _SettingsCard(
        children: [
          _buildAllergySettings(),
          const _SettingsDivider(),
          _buildFoodGoals(),
          const _SettingsDivider(),
          _buildMealSettings(),
        ],
      ),
    );

    final appSection = _SettingsSection(
      title: 'Pengaturan aplikasi',
      child: _buildAppSettings(),
    );

    final dataSection = _SettingsSection(
      title: 'Pengelolaan data',
      child: _buildDataSettings(),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact =
            windowSizeFor(constraints.maxWidth) ==
                WindowSize.compact;

        return SingleChildScrollView(
          keyboardDismissBehavior:
              ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            16,
            16,
            16,
            96,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,
                children: [
                  _buildProfileHeader(),

                  const SizedBox(height: 26),

                  if (isCompact) ...[
                    budgetSection,
                    const SizedBox(height: 24),
                    foodSection,
                    const SizedBox(height: 24),
                    appSection,
                    const SizedBox(height: 24),
                    dataSection,
                  ] else
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                            children: [
                              budgetSection,
                              const SizedBox(height: 24),
                              appSection,
                              const SizedBox(height: 24),
                              dataSection,
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: foodSection,
                        ),
                      ],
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

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: 4,
            bottom: 10,
          ),
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.15,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark
          ? c.surfaceContainerHigh
          : const Color(0xFFE6EEE1),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark
              ? c.outlineVariant.withValues(alpha: 0.35)
              : const Color(0xFFD3DFCD),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 18,
      ),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Theme.of(context)
            .colorScheme
            .outlineVariant
            .withValues(alpha: 0.55),
      ),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({
    required this.icon,
    this.color,
    this.background,
  });

  final IconData icon;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: background ?? c.primaryContainer,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        icon,
        color: color ?? c.onPrimaryContainer,
        size: 22,
      ),
    );
  }
}

class _SettingHeading extends StatelessWidget {
  const _SettingHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor,
    this.iconBackground,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color? iconColor;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Row(
      children: [
        _SettingsIcon(
          icon: icon,
          color: iconColor,
          background: iconBackground,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall
                    ?.copyWith(
                  color: c.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall
                    ?.copyWith(
                  color: c.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.iconBackground,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  final VoidCallback? onTap;
  final Widget? trailing;

  final Color? iconColor;
  final Color? iconBackground;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 52,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 4,
          ),
          child: Row(
            children: [
              _SettingsIcon(
                icon: icon,
                color: iconColor,
                background: iconBackground,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(
                        color: titleColor ?? c.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(
                        color: c.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: titleColor ??
                      c.onSurfaceVariant,
                  size: 22,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: c.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodySmall?.copyWith(
              color: c.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.options,
    required this.selected,
    required this.onToggle,
    this.isAllergy = false,
    this.enabled = true,
  });

  final List<String> options;
  final List<String> selected;
  final ValueChanged<String> onToggle;
  final bool isAllergy;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    final selectedBackground = isAllergy
        ? c.errorContainer
        : c.primaryContainer;

    final selectedForeground = isAllergy
        ? c.onErrorContainer
        : c.onPrimaryContainer;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final option in options)
          FilterChip(
            label: Text(option),
            selected: selected.contains(option),
            showCheckmark: true,
            elevation: 0,
            pressElevation: 0,
            backgroundColor: c.surfaceContainerLow,
            selectedColor: selectedBackground,
            checkmarkColor: selectedForeground,
            side: BorderSide(
              color: selected.contains(option)
                  ? selectedForeground.withValues(
                      alpha: 0.16,
                    )
                  : Colors.transparent,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 6,
            ),
            labelStyle:
                theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: selected.contains(option)
                  ? selectedForeground
                  : c.onSurface,
            ),
            onSelected: enabled
                ? (_) => onToggle(option)
                : null,
          ),
      ],
    );
  }
}

class _RupiahInputFormatter extends TextInputFormatter {
  const _RupiahInputFormatter();

  static String groupDigits(String digits) {
    if (digits.isEmpty) return '';

    final result = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      if (i > 0 &&
          (digits.length - i) % 3 == 0) {
        result.write('.');
      }

      result.write(digits[i]);
    }

    return result.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid &&
        !newValue.composing.isCollapsed) {
      return newValue;
    }

    final digits = newValue.text.replaceAll(
      RegExp(r'\D'),
      '',
    );

    if (digits.isEmpty) {
      return TextEditingValue.empty;
    }

    if (int.tryParse(digits) == null) {
      return oldValue;
    }

    final rawCursor = newValue.selection.end
        .clamp(0, newValue.text.length);

    final digitsBeforeCursor = newValue.text
        .substring(0, rawCursor)
        .replaceAll(RegExp(r'\D'), '')
        .length;

    final formatted = groupDigits(digits);

    var cursor = 0;
    var countedDigits = 0;

    while (cursor < formatted.length &&
        countedDigits < digitsBeforeCursor) {
      if (formatted[cursor] != '.') {
        countedDigits++;
      }

      cursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: cursor,
      ),
    );
  }
}
