import 'package:flutter/material.dart';

import '../atoms/password_visibility_icon.dart';
import '../atoms/primary_button.dart';
import '../molecules/app_text_field.dart';
import '../molecules/role_dropdown.dart';

const _tomatoErrorBorder = OutlineInputBorder(
  borderSide: BorderSide(color: Color(0xFFFF6347)),
);

class RegisterForm extends StatelessWidget {
  const RegisterForm({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.role,
    required this.onRoleChanged,
    required this.obscurePassword,
    required this.obscureConfirmPassword,
    required this.onTogglePasswordVisibility,
    required this.onToggleConfirmPasswordVisibility,
    required this.error,
    required this.busy,
    required this.onSubmit,
    required this.onLogin,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final String role;
  final ValueChanged<String> onRoleChanged;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final VoidCallback onTogglePasswordVisibility;
  final VoidCallback onToggleConfirmPasswordVisibility;
  final String? error;
  final bool busy;
  final VoidCallback onSubmit;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          AppTextField(
            controller: nameController,
            label: 'Full name',
            errorBorder: _tomatoErrorBorder,
            focusedErrorBorder: _tomatoErrorBorder,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Full name is required'
                : null,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: emailController,
            label: 'Email',
            keyboardType: TextInputType.emailAddress,
            errorBorder: _tomatoErrorBorder,
            focusedErrorBorder: _tomatoErrorBorder,
            validator: _validateEmail,
          ),
          const SizedBox(height: 12),
          RoleDropdown(value: role, onChanged: onRoleChanged),
          const SizedBox(height: 12),
          AppTextField(
            controller: passwordController,
            label: 'Password',
            obscure: obscurePassword,
            errorBorder: _tomatoErrorBorder,
            focusedErrorBorder: _tomatoErrorBorder,
            suffixIcon: PasswordVisibilityIcon(
              visible: obscurePassword,
              onTap: onTogglePasswordVisibility,
            ),
            validator: _validatePassword,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: confirmPasswordController,
            label: 'Confirm password',
            obscure: obscureConfirmPassword,
            errorBorder: _tomatoErrorBorder,
            focusedErrorBorder: _tomatoErrorBorder,
            suffixIcon: PasswordVisibilityIcon(
              visible: obscureConfirmPassword,
              onTap: onToggleConfirmPasswordVisibility,
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Confirm password is required';
              }
              if (value != passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          if (error != null) ...[
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: 'Create account',
              loading: busy,
              onPressed: onSubmit,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onLogin,
            child: const Text('Have an account? Log in'),
          ),
        ],
      ),
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final trimmed = value.trim();
    if (!RegExp(r'^[A-Za-z0-9]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
        .hasMatch(trimmed)) {
      return 'Invalid email format (e.g. TestEmail01@gmail.com)';
    }
    final local = trimmed.split('@').first;
    if (!local.contains(RegExp(r'[A-Z]'))) {
      return 'Email needs at least 1 uppercase letter';
    }
    if (!local.contains(RegExp(r'[0-9]'))) {
      return 'Email needs at least 1 number';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(value)) {
      return 'Password must not contain special characters';
    }
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Password needs at least 1 uppercase letter';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Password needs at least 1 number';
    }
    return null;
  }
}
