import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/theme/app_typography.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';

enum AuthMode { login, signup, forgot }

class AuthScreen extends ConsumerStatefulWidget {
  final AuthMode initialMode;
  final String? redirect;

  const AuthScreen({
    super.key,
    this.initialMode = AuthMode.login,
    this.redirect,
  });

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late AuthMode _mode;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _inlineError;
  String? _inlineErrorHint;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode mode) {
    setState(() {
      _mode = mode;
      _inlineError = null;
      _inlineErrorHint = null;
    });
    ref.read(authControllerProvider.notifier).clearError();
  }

  Future<void> _handleEmailSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _inlineError = null;
      _inlineErrorHint = null;
    });

    final controller = ref.read(authControllerProvider.notifier);
    bool success = false;

    if (_mode == AuthMode.login) {
      success = await controller.signInWithEmail(
        _emailController.text.trim(),
        _passwordController.text,
      );
    } else if (_mode == AuthMode.signup) {
      success = await controller.signUpWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
      );
    } else {
      success = await controller.sendPasswordReset(_emailController.text.trim());
      if (mounted) {
        // Always show generic message to avoid revealing email existence
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'If an account exists for this email, a password reset link has been sent.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        _switchMode(AuthMode.login);
        return;
      }
    }

    if (success && mounted) {
      if (_mode == AuthMode.signup) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created! Welcome to CricScore.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      final target = widget.redirect ?? '/home';
      context.go(target);
      return;
    }

    if (!success && mounted) {
      final authState = ref.read(authControllerProvider);
      final errorMsg = authState.errorMessage ?? 'Authentication failed. Please check your details.';
      setState(() {
        _inlineError = errorMsg;
        if (authState.errorCode == '10') {
          _inlineErrorHint =
              'Make sure the SHA-1 fingerprint is added in Firebase Console project settings.';
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.destructive,
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _inlineError = null;
      _inlineErrorHint = null;
    });

    final success =
        await ref.read(authControllerProvider.notifier).signInWithGoogle();

    if (success && mounted) {
      final target = widget.redirect ?? '/home';
      context.go(target);
      return;
    }

    if (!success && mounted) {
      final authState = ref.read(authControllerProvider);
      if (authState.status == AuthActionState.initial) {
        // Sign-in was cancelled by user; spinner is cleared, no error dialog needed
        return;
      }

      if (kDebugMode) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.bug_report, color: AppColors.destructive, size: 22),
                SizedBox(width: 8),
                Text('Google Sign-In Debug Info', style: TextStyle(fontSize: 16)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Exception Type: ${authState.rawType ?? "Unknown"}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('Raw Code: ${authState.errorCode ?? "N/A"}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  const Text('Raw Message:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  Text(authState.rawErrorMessage ?? authState.errorMessage ?? 'No message',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 12),
                  if (authState.errorCode == '10')
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Note: Code 10 (DEVELOPER_ERROR) indicates the SHA-1 fingerprint (022a39202af2216993a66c83fa14157bac031b7c) is not registered in Firebase Console for package com.cricscore.app.dev, or the Web Client ID does not match.',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/debug-info');
                },
                child: const Text('Open Debug Panel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }

      setState(() {
        _inlineError = authState.errorMessage;
        if (authState.errorCode == '10') {
          _inlineErrorHint =
              'Make sure the SHA-1 fingerprint is added in Firebase Console project settings.';
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authState.errorMessage ?? 'Google sign-in failed.'),
          backgroundColor: AppColors.destructive,
        ),
      );
    }
  }

  int _calculatePasswordStrength(String password) {
    if (password.isEmpty) return 0;
    if (password.length < 8) return 1; // Weak
    int score = 1;
    final hasUpper = password.contains(RegExp(r'[A-Z]'));
    final hasLower = password.contains(RegExp(r'[a-z]'));
    final hasDigits = password.contains(RegExp(r'[0-9]'));
    final hasSpecial = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));

    int variety = (hasUpper ? 1 : 0) +
        (hasLower ? 1 : 0) +
        (hasDigits ? 1 : 0) +
        (hasSpecial ? 1 : 0);

    if (variety >= 3 && password.length >= 8) {
      score = 3; // Strong
    } else if (variety >= 2 && password.length >= 8) {
      score = 2; // Fair
    }
    return score;
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final title = _mode == AuthMode.login
        ? 'Welcome back'
        : _mode == AuthMode.signup
            ? 'Create your account'
            : 'Reset password';

    final subtitle = _mode == AuthMode.login
        ? 'Sign in to track matches, teams, and stats'
        : _mode == AuthMode.signup
            ? 'Join the local cricket community'
            : "We'll send a password recovery link";

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Banner with Cricket Branding
            Container(
              height: 170,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppGradients.hero,
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_mode != AuthMode.login)
                        IconButton(
                          onPressed: () => _switchMode(AuthMode.login),
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.15),
                          ),
                        )
                      else
                        const SizedBox(height: 36),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.sports_cricket,
                                color: Colors.white, size: 26),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'CricScore',
                            style: AppTypography.textTheme(
                                    Colors.white, Colors.white70)
                                .displaySmall
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Form Card
            Transform.translate(
              offset: const Offset(0, -16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 440),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color:
                          isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: isDark ? 0.35 : 0.05),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: isDark
                                    ? AppColors.darkMutedForeground
                                    : AppColors.lightMutedForeground,
                                fontSize: 13,
                              ),
                        ),
                        const SizedBox(height: 18),

                        // Inline Error Banner
                        if (_inlineError != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.destructive.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.destructive
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.error_outline,
                                        color: AppColors.destructive, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _inlineError!,
                                        style: const TextStyle(
                                          color: AppColors.destructive,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (_inlineErrorHint != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    _inlineErrorHint!,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.black87,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Primary "Continue with Google" on Login & Signup
                        if (_mode != AuthMode.forgot) ...[
                          ElevatedButton(
                            onPressed: authState.isLoading
                                ? null
                                : _handleGoogleSignIn,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark
                                  ? const Color(0xFF1F1F1F)
                                  : Colors.white,
                              foregroundColor: isDark
                                  ? Colors.white
                                  : const Color(0xFF1F1F1F),
                              elevation: 1,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : const Color(0xFFDADCE0),
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  child: const Text(
                                    'G',
                                    style: TextStyle(
                                      fontFamily: 'serif',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF4285F4),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Flexible(
                                  child: Text(
                                    'Continue with Google',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : AppColors.lightBorder,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'OR',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                    color: isDark
                                        ? AppColors.darkMutedForeground
                                        : AppColors.lightMutedForeground,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : AppColors.lightBorder,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Sign up: Full name
                        if (_mode == AuthMode.signup) ...[
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Full name',
                              hintText: 'Virat Kohli',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Please enter your name'
                                : null,
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Email Field
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            hintText: 'player@example.com',
                            prefixIcon: Icon(Icons.email_outlined, size: 20),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Please enter your email';
                            }
                            if (!v.contains('@') || !v.contains('.')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // Password Field
                        if (_mode != AuthMode.forgot) ...[
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            onChanged: _mode == AuthMode.signup
                                ? (_) => setState(() {})
                                : null,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(
                                      () => _obscurePassword = !_obscurePassword);
                                },
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Please enter your password';
                              }
                              if (_mode == AuthMode.signup && v.length < 8) {
                                return 'Password must be at least 8 characters';
                              }
                              if (_mode == AuthMode.login && v.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),

                          // Password Strength Hint (Signup mode)
                          if (_mode == AuthMode.signup) ...[
                            const SizedBox(height: 6),
                            Builder(
                              builder: (context) {
                                final strength = _calculatePasswordStrength(
                                    _passwordController.text);
                                final isFair = strength == 2;
                                final isStrong = strength == 3;
                                final label = _passwordController.text.isEmpty
                                    ? 'Minimum 8 characters'
                                    : isStrong
                                        ? 'Strong password'
                                        : isFair
                                            ? 'Fair (add special characters or numbers)'
                                            : 'Weak (min 8 characters)';
                                final color = _passwordController.text.isEmpty
                                    ? (isDark
                                        ? AppColors.darkMutedForeground
                                        : AppColors.lightMutedForeground)
                                    : isStrong
                                        ? AppColors.success
                                        : isFair
                                            ? AppColors.warning
                                            : AppColors.destructive;

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: _passwordController.text.isEmpty
                                            ? 0.0
                                            : strength / 3.0,
                                        backgroundColor: isDark
                                            ? AppColors.darkBorder
                                            : AppColors.lightBorder,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(color),
                                        minHeight: 4,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                          const SizedBox(height: 14),
                        ],

                        // Confirm Password (Signup mode)
                        if (_mode == AuthMode.signup) ...[
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            decoration: InputDecoration(
                              labelText: 'Confirm password',
                              prefixIcon:
                                  const Icon(Icons.lock_reset, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() => _obscureConfirmPassword =
                                      !_obscureConfirmPassword);
                                },
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Please confirm your password';
                              }
                              if (v != _passwordController.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Forgot password helper link (Login mode)
                        if (_mode == AuthMode.login)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _switchMode(AuthMode.forgot),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Forgot password?',
                                style: TextStyle(
                                  color: AppColors.lightPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),

                        // Email Submit Button (Sign in / Create account / Send reset link)
                        ElevatedButton(
                          onPressed:
                              authState.isLoading ? null : _handleEmailSubmit,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: authState.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _mode == AuthMode.login
                                      ? 'Sign in'
                                      : _mode == AuthMode.signup
                                          ? 'Create account'
                                          : 'Send reset link',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 16),

                        // Bottom Switcher
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _mode == AuthMode.login
                                    ? "Don't have an account?"
                                    : _mode == AuthMode.signup
                                        ? 'Already have an account?'
                                        : '',
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkMutedForeground
                                      : AppColors.lightMutedForeground,
                                  fontSize: 13,
                                ),
                              ),
                              TextButton(
                                onPressed: () => _switchMode(
                                  _mode == AuthMode.login
                                      ? AuthMode.signup
                                      : AuthMode.login,
                                ),
                                style: TextButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  _mode == AuthMode.login
                                      ? 'Sign up'
                                      : _mode == AuthMode.signup
                                          ? 'Sign in'
                                          : 'Back to sign in',
                                  style: const TextStyle(
                                    color: AppColors.lightPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
