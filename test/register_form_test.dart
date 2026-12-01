import 'package:flutter/material.dart';
import 'package:flutter_application_4/widgets/organisms/register_form.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('accepts standard emails and passwords with symbols', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final confirmPassword = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RegisterForm(
              formKey: formKey,
              nameController: name,
              emailController: email,
              passwordController: password,
              confirmPasswordController: confirmPassword,
              obscurePassword: true,
              obscureConfirmPassword: true,
              onTogglePasswordVisibility: () {},
              onToggleConfirmPasswordVisibility: () {},
              error: null,
              busy: false,
              onSubmit: () => formKey.currentState!.validate(),
              onLogin: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(DropdownButton<String>), findsNothing);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Student');
    await tester.enterText(fields.at(1), 'alex.student@example.com');
    await tester.enterText(fields.at(2), 'Longer!Password');
    await tester.enterText(fields.at(3), 'Longer!Password');
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Email needs at least 1 uppercase letter'), findsNothing);
    expect(find.text('Email needs at least 1 number'), findsNothing);
    expect(
      find.text('Password must not contain special characters'),
      findsNothing,
    );
    expect(find.text('Password must be at least 8 characters'), findsNothing);

    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
  });
}
