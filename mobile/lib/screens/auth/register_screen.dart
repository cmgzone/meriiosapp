import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_colors.dart';
import '../../config/app_config.dart';
import '../../config/spacing.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.register(
        email: _email.text.trim(),
        password: _password.text,
        displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
      );
    } catch (e) {
      if (mounted) {
        final s = e.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.startsWith('Exception: ') ? s.substring(11) : s),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.xxl,
              vertical: Spacing.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create account',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: context.appText,
                      ),
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      'Use your Merishaw mailbox credentials. We verify them against Mailcow before saving.',
                      style: TextStyle(
                        fontSize: 14,
                        color: context.appMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: Spacing.xxxl),
                    _Field(
                      label: 'Display name (optional)',
                      child: TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          hintText: 'Jane Doe',
                          prefixIcon: Icon(Icons.person_outline, size: 20),
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    _Field(
                      label: 'Email',
                      child: TextFormField(
                        controller: _email,
                        decoration: const InputDecoration(
                          hintText: 'staff@${AppConfig.schoolDomain}',
                          helperText:
                              'Use your full @${AppConfig.schoolDomain} address.',
                          prefixIcon: Icon(Icons.alternate_email, size: 20),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const ['email'],
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final value = v?.trim().toLowerCase() ?? '';
                          if (!value.contains('@')) {
                            return 'Enter a valid email';
                          }
                          if (!value.endsWith('@${AppConfig.schoolDomain}')) {
                            return 'Use your @${AppConfig.schoolDomain} mailbox';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    _Field(
                      label: 'Mailbox password',
                      child: TextFormField(
                        controller: _password,
                        decoration: InputDecoration(
                          hintText: 'Min 6 characters',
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
                        validator: (v) => (v == null || v.length < 6)
                            ? 'Min 6 characters'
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
                          : const Text('Create account'),
                    ),
                    const SizedBox(height: Spacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: context.appMuted,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.go('/login'),
                          child: Text(
                            'Log in',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: context.appPrimaryText,
                              fontWeight: FontWeight.w600,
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
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  const _Field({required this.label, required this.child});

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
