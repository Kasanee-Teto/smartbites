// Owner: Louis | FR: FR-01 (PRD v1.2 — Option B Local Demo Auth)
// Layar masuk demo lokal (UI-only, tanpa backend).

import 'package:budget_bites/core/constants/app_constants.dart';
import 'package:budget_bites/core/widgets/app_logo.dart';
import 'package:budget_bites/core/widgets/responsive_layout.dart';
import 'package:budget_bites/core/widgets/sdg_badge.dart';
import 'package:budget_bites/features/auth/screens/register_screen.dart';
import 'package:budget_bites/features/auth/services/local_auth_service.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.onAuthenticated,
    this.authService = const LocalAuthService(),
    super.key,
  });

  final ValueChanged<LocalAuthSession> onAuthenticated;
  final LocalAuthService authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final result = await widget.authService.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.success && result.session != null) {
      widget.onAuthenticated(result.session!);
    } else {
      setState(() => _errorMessage = result.errorMessage);
    }
  }

  Future<void> _submitDemoLogin() async {
    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });
    final result = await widget.authService.loginAsDemo();
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.success && result.session != null) {
      widget.onAuthenticated(result.session!);
    } else {
      setState(() => _errorMessage = result.errorMessage);
    }
  }

  Future<void> _openRegister() async {
    final session = await Navigator.of(context).push<LocalAuthSession>(
      MaterialPageRoute(
        builder: (_) => RegisterScreen(authService: widget.authService),
      ),
    );
    if (!mounted || session == null) return;
    widget.onAuthenticated(session);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveLayout(
          compact: _buildContent,
          medium: _buildWideWrapper,
          expanded: _buildWideWrapper,
        ),
      ),
    );
  }

  Widget _buildWideWrapper(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spaceLg),
          child: Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: _buildFormBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _buildFormBody(context),
    );
  }

  Widget _buildFormBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(AppConstants.spaceLg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: AppLogo(size: 64)),
            const SizedBox(height: AppConstants.spaceMd),
            Semantics(
              header: true,
              child: Text(
                'Masuk ke SmartBites',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),
            Text(
              'Atur makan sehat sesuai budget harianmu',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            const Center(
              child: Wrap(
                spacing: AppConstants.spaceSm,
                runSpacing: AppConstants.spaceXs,
                alignment: WrapAlignment.center,
                children: [SdgBadge.sdg3(), SdgBadge.sdg12()],
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(color: colors.outlineVariant.withAlpha(100)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: colors.primary),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(
                    child: Text(
                      'Mode demo lokal — data tersimpan di perangkat ini tanpa backend.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 18,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
            ],
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: LocalAuthService.validateEmail,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'nama@contoh.id',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: LocalAuthService.validatePassword,
              onFieldSubmitted: (_) => _submitLogin(),
              decoration: InputDecoration(
                labelText: 'Kata Sandi',
                hintText: 'Minimal 8 karakter',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            FilledButton(
              onPressed: _isSubmitting ? null : _submitLogin,
              child: const Text('Masuk'),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _submitDemoLogin,
              icon: const Icon(Icons.person_outline_rounded),
              label: const Text('Masuk dengan Akun Demo (Rani)'),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Belum punya akun?',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  onPressed: _isSubmitting ? null : _openRegister,
                  child: const Text('Daftar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
