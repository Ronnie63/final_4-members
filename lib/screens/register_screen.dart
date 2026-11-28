import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/navigation_refresh_observer.dart';
import '../providers/auth_provider.dart';
import '../widgets/atoms/loading_state.dart';
import '../widgets/molecules/register_header.dart';
import '../widgets/organisms/register_form.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _returningToLogin = false;
  String _role = 'student';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    await auth.register(
      _name.text.trim(),
      _email.text.trim(),
      _pass.text,
      _role,
    );
    if (!mounted) return;
    if (auth.error != null) return;
    setState(() => _returningToLogin = true);
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_returningToLogin) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LoadingState(),
              SizedBox(height: 16),
              Text('Account created. Returning to login...'),
            ],
          ),
        ),
      );
    }
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: NavigationLoadingBody(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                children: [
                  const RegisterHeader(),
                  const SizedBox(height: 24),
                  RegisterForm(
                    formKey: _formKey,
                    nameController: _name,
                    emailController: _email,
                    passwordController: _pass,
                    confirmPasswordController: _confirm,
                    role: _role,
                    onRoleChanged: (role) => setState(() => _role = role),
                    obscurePassword: _obscurePass,
                    obscureConfirmPassword: _obscureConfirm,
                    onTogglePasswordVisibility: () =>
                        setState(() => _obscurePass = !_obscurePass),
                    onToggleConfirmPasswordVisibility: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    error: auth.error,
                    busy: auth.busy,
                    onSubmit: _submit,
                    onLogin: () {
                      auth.clearError();
                      Navigator.pop(context);
                    },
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
