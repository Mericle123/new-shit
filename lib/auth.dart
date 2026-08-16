import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'app_ui.dart';

enum AppRole { user, admin, superAdmin }

extension AppRolePresentation on AppRole {
  String get label => switch (this) {
    AppRole.user => 'Member',
    AppRole.admin => 'Admin',
    AppRole.superAdmin => 'Super Admin',
  };

  String get landingLabel => switch (this) {
    AppRole.user => 'Athletic Commons',
    AppRole.admin => 'Partner portal',
    AppRole.superAdmin => 'Admin Control',
  };
}

class AppSession {
  const AppSession({
    this.userId,
    required this.role,
    required this.displayName,
    required this.email,
    this.isGuest = false,
  });

  const AppSession.guest()
    : userId = null,
      role = AppRole.user,
      displayName = 'Guest',
      email = '',
      isGuest = true;

  const AppSession.member()
    : userId = 'preview-member',
      role = AppRole.user,
      displayName = 'Alex Thompson',
      email = 'user@athleticcommons.app',
      isGuest = false;

  final String? userId;
  final AppRole role;
  final String displayName;
  final String email;
  final bool isGuest;
}

class RolePermissions {
  const RolePermissions._();

  static bool canOpenAdminPortal(AppRole role) => role != AppRole.user;
  static bool canManageGrounds(AppRole role) => role != AppRole.user;
  static bool canManageBookings(AppRole role) => role != AppRole.user;
  static bool canViewReports(AppRole role) => role != AppRole.user;
  static bool canManageOwners(AppRole role) => role == AppRole.superAdmin;
  static bool canManageAdmins(AppRole role) => role == AppRole.superAdmin;
  static bool canManageRoles(AppRole role) => role == AppRole.superAdmin;
  static bool canChangeSystemSettings(AppRole role) =>
      role == AppRole.superAdmin;
  static bool canViewActivityLogs(AppRole role) => role == AppRole.superAdmin;
}

abstract interface class AuthService {
  Stream<void> get passwordRecoveryEvents;
  Future<AppSession?> restoreSession();
  Future<AppSession> authenticate({
    required String identifier,
    required String password,
  });
  Future<AppSession> signUp({
    required String displayName,
    required String email,
    required String password,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> updatePassword(String password);
  Future<void> signOut();
}

class DemoAuthService implements AuthService {
  const DemoAuthService();

  @override
  Stream<void> get passwordRecoveryEvents => const Stream<void>.empty();

  @override
  Future<AppSession?> restoreSession() async => null;

  @override
  Future<AppSession> authenticate({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));

    final normalized = identifier.trim().toLowerCase();
    if (password != 'Athletic@123') {
      throw const AuthException(
        'The account details do not match. Check them and try again.',
      );
    }

    if (normalized == 'user' ||
        normalized == 'alex' ||
        normalized == 'user@athleticcommons.app') {
      return const AppSession.member();
    }
    if (normalized == 'admin' ||
        normalized == 'marcus' ||
        normalized == 'admin@athleticcommons.app') {
      return const AppSession(
        role: AppRole.admin,
        displayName: 'Marcus Sterling',
        email: 'admin@athleticcommons.app',
      );
    }
    if (normalized == 'superadmin' ||
        normalized == 'super admin' ||
        normalized == 'superadmin@athleticcommons.app') {
      return const AppSession(
        role: AppRole.superAdmin,
        displayName: 'Jordan Campbell',
        email: 'superadmin@athleticcommons.app',
      );
    }

    throw const AuthException(
      'No Athletic Commons account was found for that identifier.',
    );
  }

  @override
  Future<AppSession> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async => AppSession(
    userId: 'preview-member',
    role: AppRole.user,
    displayName: displayName,
    email: email,
  );

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String password) async {}

  @override
  Future<void> signOut() async {}
}

class AdminAuthService extends DemoAuthService {
  const AdminAuthService();

  @override
  Future<AppSession> authenticate({
    required String identifier,
    required String password,
  }) async {
    final session = await super.authenticate(
      identifier: identifier,
      password: password,
    );
    if (session.role == AppRole.user) {
      throw const AuthException(
        'This account does not have access to the Athletic Commons Admin app.',
      );
    }
    return session;
  }
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    required this.authService,
    required this.onAuthenticated,
  });

  final AuthService authService;
  final ValueChanged<AppSession> onAuthenticated;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  final _controller = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_controller.text.length < 10 || _saving) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Use at least 10 characters.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.authService.updatePassword(_controller.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully.')),
      );
      Navigator.of(context).pop();
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Choose a new password')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _controller,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(
                  labelText: 'New password',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Updating…' : 'Update password'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _submitting = false;
  var _obscure = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final session = await widget.authService.signUp(
        displayName: _name.text,
        email: _email.text,
        password: _password.text,
      );
      if (mounted) widget.onAuthenticated(session);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AthleticCommonsLogo(size: 80),
                    const SizedBox(height: 22),
                    const Text(
                      'Join Athletic Commons',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Save bookings, receipts, and preferences across devices.',
                      textAlign: TextAlign.center,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      _LoginErrorBanner(message: _error!),
                    ],
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 2
                          ? 'Enter your full name.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email address',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (value) => value?.contains('@') == true
                          ? null
                          : 'Enter a valid email address.',
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Show password' : 'Hide password',
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => (value?.length ?? 0) < 10
                          ? 'Use at least 10 characters.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      child: Text(
                        _submitting ? 'Creating account…' : 'Create account',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'By creating an account, you agree to the Terms and Privacy Policy.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Color(0xFF68736E)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onAuthenticated,
    this.authService = const DemoAuthService(),
    this.adminPortal = false,
  });

  final ValueChanged<AppSession> onAuthenticated;
  final AuthService authService;
  final bool adminPortal;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _identifierFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;
  bool _showDemoAccess = false;
  String? _authError;

  bool get _hasInput =>
      _identifierController.text.trim().isNotEmpty &&
      _passwordController.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _identifierController.addListener(_inputChanged);
    _passwordController.addListener(_inputChanged);
  }

  void _inputChanged() {
    if (_authError != null) {
      setState(() => _authError = null);
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _identifierController
      ..removeListener(_inputChanged)
      ..dispose();
    _passwordController
      ..removeListener(_inputChanged)
      ..dispose();
    _identifierFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _authError = null;
    });

    try {
      final session = await widget.authService.authenticate(
        identifier: _identifierController.text,
        password: _passwordController.text,
      );
      if (!mounted) {
        return;
      }
      HapticFeedback.mediumImpact();
      widget.onAuthenticated(session);
    } on AuthException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _authError = error.message);
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          error.message,
          TextDirection.ltr,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _useDemoAccount(String identifier) {
    _identifierController.text = identifier;
    _passwordController.text = 'Athletic@123';
    _passwordFocus.unfocus();
  }

  Future<void> _openForgotPassword() async {
    final controller = TextEditingController(
      text: _identifierController.text.contains('@')
          ? _identifierController.text
          : '',
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        var sent = false;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 22 + bottomInset),
              child: sent
                  ? _PasswordResetSent(
                      onDone: () => Navigator.of(sheetContext).pop(),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        const Text(
                          'Reset your password',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Enter your account email and we’ll send secure reset instructions.',
                          style: TextStyle(
                            color: Color(0xFF68736E),
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: controller,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Account email',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: () async {
                              if (!controller.text.contains('@')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a valid email address first.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              try {
                                await widget.authService.sendPasswordReset(
                                  controller.text,
                                );
                                if (sheetContext.mounted) {
                                  setSheetState(() => sent = true);
                                }
                              } on AuthException catch (error) {
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(
                                    sheetContext,
                                  ).showSnackBar(
                                    SnackBar(content: Text(error.message)),
                                  );
                                }
                              }
                            },
                            child: const Text('Send reset instructions'),
                          ),
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      backgroundColor: appCanvas,
      body: AutofillGroup(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(22, 28, 22, 28 + bottomInset),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 56 - bottomInset,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Align(
                            alignment: Alignment.center,
                            child: AthleticCommonsLogo(size: 92),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            widget.adminPortal
                                ? 'Admin access'
                                : 'Welcome back',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF17201C),
                              fontSize: 29,
                              height: 1.1,
                              letterSpacing: -0.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            widget.adminPortal
                                ? 'Sign in to manage grounds, bookings, reports, and platform operations.'
                                : 'Sign in to manage your bookings and Athletic Commons experience.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF69736F),
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 28),
                          if (_authError != null) ...[
                            _LoginErrorBanner(message: _authError!),
                            const SizedBox(height: 14),
                          ],
                          _LoginFieldLabel(
                            label: 'Email, username, or phone',
                            child: TextFormField(
                              controller: _identifierController,
                              focusNode: _identifierFocus,
                              enabled: !_isLoading,
                              textInputAction: TextInputAction.next,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [
                                AutofillHints.username,
                                AutofillHints.email,
                                AutofillHints.telephoneNumber,
                              ],
                              onFieldSubmitted: (_) =>
                                  _passwordFocus.requestFocus(),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your account identifier.';
                                }
                                if (value.trim().length < 3) {
                                  return 'Use at least 3 characters.';
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: widget.adminPortal
                                    ? 'admin@athleticcommons.app'
                                    : 'alex@example.com',
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 17),
                          _LoginFieldLabel(
                            label: 'Password',
                            child: TextFormField(
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              enabled: !_isLoading,
                              obscureText: _obscurePassword,
                              enableSuggestions: false,
                              autocorrect: false,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) =>
                                  _hasInput ? _submit() : null,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Enter your password.';
                                }
                                if (value.length < 8) {
                                  return 'Password must be at least 8 characters.';
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: 'Enter your password',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: Semantics(
                                  button: true,
                                  label: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  child: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    onPressed: _isLoading
                                        ? null
                                        : () => setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              SizedBox(
                                width: 28,
                                height: 38,
                                child: Checkbox(
                                  value: _rememberMe,
                                  onChanged: _isLoading
                                      ? null
                                      : (value) => setState(
                                          () => _rememberMe = value ?? false,
                                        ),
                                  activeColor: appGreen,
                                ),
                              ),
                              const SizedBox(width: 7),
                              const Text(
                                'Remember me',
                                style: TextStyle(
                                  color: Color(0xFF48534E),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : _openForgotPassword,
                                child: const Text('Forgot password?'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 54,
                            child: FilledButton(
                              onPressed: !_isLoading && _hasInput
                                  ? _submit
                                  : null,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                child: _isLoading
                                    ? const SizedBox(
                                        key: ValueKey('login-loading'),
                                        width: 23,
                                        height: 23,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.4,
                                        ),
                                      )
                                    : const Row(
                                        key: ValueKey('login-label'),
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Sign in securely',
                                            style: TextStyle(fontSize: 15),
                                          ),
                                          SizedBox(width: 8),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 19,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 17),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                color: Color(0xFF7D8983),
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    widget.adminPortal
                                        ? 'Protected admin access • Role verified automatically'
                                        : 'Secure access • Role detected automatically',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          if (widget.authService is DemoAuthService)
                            _DemoAccessCard(
                              expanded: _showDemoAccess,
                              onToggle: () => setState(
                                () => _showDemoAccess = !_showDemoAccess,
                              ),
                              onUse: _useDemoAccount,
                              adminOnly: widget.adminPortal,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoginFieldLabel extends StatelessWidget {
  const _LoginFieldLabel({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF35413B),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _LoginErrorBanner extends StatelessWidget {
  const _LoginErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEEEE),
          border: Border.all(color: const Color(0xFFF3BEBE)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFB62A2A),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Color(0xFF8F2020),
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoAccessCard extends StatelessWidget {
  const _DemoAccessCard({
    required this.expanded,
    required this.onToggle,
    required this.onUse,
    required this.adminOnly,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<String> onUse;
  final bool adminOnly;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5F1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFC7E3D9)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.key_outlined, color: appGreen, size: 19),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Preview accounts',
                      style: TextStyle(
                        color: Color(0xFF235444),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: appGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 11),
              child: Column(
                children: [
                  const Divider(color: Color(0xFFC8E0D7), height: 1),
                  const SizedBox(height: 8),
                  if (!adminOnly)
                    _DemoAccountRow(
                      label: 'Member',
                      identifier: 'user',
                      onUse: onUse,
                    ),
                  _DemoAccountRow(
                    label: 'Admin',
                    identifier: 'admin',
                    onUse: onUse,
                  ),
                  _DemoAccountRow(
                    label: 'Super Admin',
                    identifier: 'superadmin',
                    onUse: onUse,
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(8, 5, 8, 0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 14,
                          color: Color(0xFF5E766D),
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Preview password: Athletic@123',
                            style: TextStyle(
                              color: Color(0xFF5E766D),
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoAccountRow extends StatelessWidget {
  const _DemoAccountRow({
    required this.label,
    required this.identifier,
    required this.onUse,
  });

  final String label;
  final String identifier;
  final ValueChanged<String> onUse;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onUse(identifier),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: appGreen,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF2E4B41),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              'Use $identifier',
              style: const TextStyle(
                color: appGreen,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(Icons.chevron_right_rounded, color: appGreen, size: 17),
          ],
        ),
      ),
    );
  }
}

class _PasswordResetSent extends StatelessWidget {
  const _PasswordResetSent({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8),
        Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(
            color: Color(0xFFE0F5EC),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            color: appGreen,
            size: 34,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Check your inbox',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        const Text(
          'If that account exists, secure reset instructions are on the way.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF67726D),
            fontSize: 13,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(onPressed: onDone, child: const Text('Done')),
        ),
      ],
    );
  }
}

class AthleticCommonsLogo extends StatelessWidget {
  const AthleticCommonsLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Athletic Commons logo',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF17A44A),
          borderRadius: BorderRadius.circular(size * 0.23),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F007B57),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        padding: EdgeInsets.all(size * 0.09),
        child: CustomPaint(painter: _AthleticLogoPainter()),
      ),
    );
  }
}

class _AthleticLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = size.width * 0.095;
    final filled = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);

    canvas.drawCircle(center, size.width * 0.405, white);
    canvas.drawLine(
      Offset(size.width * 0.095, size.height * 0.51),
      Offset(size.width * 0.905, size.height * 0.51),
      white,
    );
    canvas.drawCircle(center, size.width * 0.085, filled);

    final top = Path()
      ..moveTo(size.width * 0.28, size.height * 0.29)
      ..lineTo(size.width * 0.28, size.height * 0.19)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.08,
        size.width * 0.72,
        size.height * 0.19,
      )
      ..lineTo(size.width * 0.72, size.height * 0.29);
    canvas.drawPath(top, white);

    final bottom = Path()
      ..moveTo(size.width * 0.27, size.height * 0.79)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.58,
        size.width * 0.73,
        size.height * 0.79,
      );
    canvas.drawPath(bottom, white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
