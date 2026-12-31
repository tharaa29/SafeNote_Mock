import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/safenote_logo.dart';

/// Secure blue-white email & password login screen with local account creation,
/// inline validation, visibility toggle, remember-me, and brute-force cooldown.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onAuthenticated,
  });

  final ValueChanged<String> onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isCreateMode = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  bool _hasAccount = false;
  String? _errorMessage;
  int _lockoutSeconds = 0;

  @override
  void initState() {
    super.initState();
    _loadAccountHint();
  }

  Future<void> _loadAccountHint() async {
    final exists = await AuthService.hasLocalAccount();
    final savedEmail = await AuthService.getSavedEmail();
    if (!mounted) return;
    setState(() {
      _hasAccount = exists;
      if (!exists) {
        _isCreateMode = true;
      }
      if (savedEmail != null && savedEmail.isNotEmpty) {
        _emailController.text = savedEmail;
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Please enter your email address';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Please enter your password';
    }
    if (password.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (_isCreateMode) {
      final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
      final hasDigit = RegExp(r'\d').hasMatch(password);
      if (!hasLetter || !hasDigit) {
        return 'Include at least one letter and one number';
      }
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (!_isCreateMode) return null;
    if ((value ?? '') != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    final AuthResult result = _isCreateMode
        ? await AuthService.register(
            email: email,
            password: password,
            rememberMe: _rememberMe,
          )
        : await AuthService.signIn(
            email: email,
            password: password,
            rememberMe: _rememberMe,
          );

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (result.success) {
      widget.onAuthenticated(email);
      return;
    }

    setState(() {
      _errorMessage = result.errorMessage;
      _lockoutSeconds = result.lockoutSecondsRemaining;
    });
  }

  void _toggleMode() {
    setState(() {
      _isCreateMode = !_isCreateMode;
      _errorMessage = null;
      _lockoutSeconds = 0;
      _confirmPasswordController.clear();
      _formKey.currentState?.reset();
    });
  }

  Future<void> _showForgotPasswordDialog() async {
    final colors = Theme.of(context).colorScheme;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.lock_reset_rounded, color: colors.primary, size: 32),
        title: const Text('Reset local account?'),
        content: const Text(
          'SafeNote stores your credentials only on this device with no cloud recovery server. '
          'You can create a new local account to reset access.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await AuthService.resetLocalAccount();
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!mounted) return;
              setState(() {
                _hasAccount = false;
                _isCreateMode = true;
                _errorMessage = null;
                _lockoutSeconds = 0;
                _passwordController.clear();
                _confirmPasswordController.clear();
              });
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand mark & heading
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(alpha: isDark ? 0.45 : 0.7),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: const SafeNoteLogo(size: 64, borderRadius: 18),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _isCreateMode ? 'Create your SafeNote account' : 'Welcome back',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isCreateMode
                        ? 'Set up your email and password to protect your local workspace.'
                        : 'Sign in with your email and password to access your notes.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Form card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Mode switcher pills
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppTheme.darkBackground
                                    : AppTheme.softBlueTint,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: colors.outlineVariant),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _ModeTab(
                                      label: 'Sign In',
                                      selected: !_isCreateMode,
                                      onTap: _isCreateMode ? _toggleMode : null,
                                    ),
                                  ),
                                  Expanded(
                                    child: _ModeTab(
                                      label: 'Create Account',
                                      selected: _isCreateMode,
                                      onTap: !_isCreateMode ? _toggleMode : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Error banner
                            if (_errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colors.errorContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      _lockoutSeconds > 0
                                          ? Icons.timer_outlined
                                          : Icons.error_outline_rounded,
                                      color: colors.onErrorContainer,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: TextStyle(
                                          color: colors.onErrorContainer,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Email field
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              validator: _validateEmail,
                              decoration: const InputDecoration(
                                labelText: 'Email address',
                                hintText: 'you@example.com',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Password field
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: _isCreateMode
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              autofillHints: [
                                _isCreateMode
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              validator: _validatePassword,
                              onFieldSubmitted: (_) {
                                if (!_isCreateMode) _submit();
                              },
                              decoration: InputDecoration(
                                labelText: 'Password',
                                hintText: _isCreateMode
                                    ? 'Min. 8 chars (letter + number)'
                                    : 'Enter your password',
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),

                            // Confirm password (Create Account mode)
                            if (_isCreateMode) ...[
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmPasswordController,
                                obscureText: _obscureConfirmPassword,
                                textInputAction: TextInputAction.done,
                                validator: _validateConfirmPassword,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Confirm password',
                                  hintText: 'Re-enter your password',
                                  prefixIcon: const Icon(Icons.verified_user_outlined),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _obscureConfirmPassword =
                                          !_obscureConfirmPassword,
                                    ),
                                    tooltip: _obscureConfirmPassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    icon: Icon(
                                      _obscureConfirmPassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 10),

                            // Remember me & Forgot password row
                            Row(
                              children: [
                                Checkbox(
                                  value: _rememberMe,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: (value) => setState(
                                    () => _rememberMe = value ?? false,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _rememberMe = !_rememberMe,
                                  ),
                                  child: Text(
                                    'Remember me',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (!_isCreateMode && _hasAccount)
                                  TextButton(
                                    onPressed: _showForgotPasswordDialog,
                                    child: const Text('Forgot?'),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Primary action button
                            FilledButton(
                              onPressed: _isSubmitting ? null : _submit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          _isCreateMode
                                              ? Icons.person_add_alt_1_rounded
                                              : Icons.login_rounded,
                                          size: 19,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isCreateMode
                                              ? 'Create Account'
                                              : 'Sign In',
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Security assurance badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_rounded,
                        size: 15,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Passwords are salted & hashed locally — never stored in plain text.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? colors.onPrimary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
