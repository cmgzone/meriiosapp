import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../config/app_config.dart';
import '../../config/spacing.dart';
import '../../services/auth_service.dart';
import '../../ui/brand_mark.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.login(_loginAddress(), _password.text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_cleanError(e))));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _cleanError(Object e) {
    final s = e.toString();
    return s.startsWith('Exception: ') ? s.substring(11) : s;
  }

  String _loginAddress() {
    return _email.text.trim().toLowerCase();
  }

  String? _validateLogin(String? raw) {
    final value = raw?.trim().toLowerCase() ?? '';
    if (value.isEmpty) return 'Enter your email or username';
    if (value.contains(RegExp(r'\s'))) return 'Remove spaces';

    if (!value.contains('@')) {
      if (!RegExp(r'^[a-z0-9._%+-]+$').hasMatch(value)) {
        return 'Enter a valid username';
      }
      return null;
    }

    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value)) {
      return 'Enter a valid email';
    }
    if (!value.endsWith('@${AppConfig.schoolDomain}')) {
      return 'Use your @${AppConfig.schoolDomain} mailbox';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.xxl,
              vertical: Spacing.xxxl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandMark(width: 180)),
                    const SizedBox(height: Spacing.lg),
                    Text(
                      'Welcome back',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: context.appText,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      'Sign in with your Merishaw mailbox.',
                      style: TextStyle(
                        fontSize: 14.5,
                        color: context.appMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: Spacing.xxxl),
                    _LabeledField(
                      label: 'Email or username',
                      child: TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(
                          hintText: 'admin or staff@${AppConfig.schoolDomain}',
                          helperText:
                              'Admins may use username; staff may use full mailbox address.',
                          prefixIcon: Icon(Icons.alternate_email, size: 20),
                        ),
                        keyboardType: TextInputType.text,
                        autofillHints: const ['username', 'email'],
                        textInputAction: TextInputAction.next,
                        validator: _validateLogin,
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    _LabeledField(
                      label: 'Password',
                      child: TextFormField(
                        controller: _password,
                        decoration: InputDecoration(
                          hintText: 'Your mailbox password',
                          prefixIcon: const Icon(Icons.lock_outline, size: 20),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Enter your password'
                            : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(height: Spacing.xxl),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Log in'),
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

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: context.appTextSoft,
          ),
        ),
        const SizedBox(height: Spacing.xs),
        child,
      ],
    );
  }
}
