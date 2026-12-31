import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import 'session_controller.dart';
import 'widgets.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final ok = await guarded(
      context,
      () => ref
          .read(sessionProvider.notifier)
          .signIn(email: _email.text, password: _password.text),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) context.pop();
  }

  Future<void> _useDemoAccount() async {
    final loaded = await guarded(context, () async {
      final account = jsonDecode(
        await rootBundle.loadString('assets/data/demo_account.json'),
      ) as Map<String, Object?>;
      _email.text = account['email']! as String;
      _password.text = account['password']! as String;
    });
    if (loaded && mounted) await _submit();
  }

  @override
  Widget build(BuildContext context) => AuthFormFrame(
    title: 'Sign in',
    formKey: _form,
    children: [
      const Text(
        'Accounts live on this device only. The demo account comes with past '
        'orders, addresses and a wishlist.',
      ),
      TextFormField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Email'),
        validator: Validators.email,
      ),
      PasswordField(
        controller: _password,
        onSubmitted: _submit,
        validator: (value) => (value ?? '').isEmpty ? 'Enter a password' : null,
      ),
      BusyButton(label: 'Sign in', busy: _busy, onPressed: _submit),
      OutlinedButton(
        onPressed: _busy ? null : _useDemoAccount,
        child: const Text('Use the demo account'),
      ),
      TextButton(
        onPressed: _busy ? null : () => context.pushReplacement('/register'),
        child: const Text('Create an account'),
      ),
    ],
  );
}
