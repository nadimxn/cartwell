import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/layout.dart';
import 'session_controller.dart';
import 'widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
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
          .register(
            name: _name.text,
            email: _email.text,
            password: _password.text,
          ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) context.pop();
  }

  @override
  Widget build(BuildContext context) => AuthFormFrame(
    title: 'Create an account',
    formKey: _form,
    children: [
      const Text(
        'Your cart, wishlist and orders move into the new account. It is '
        'stored on this device only.',
      ),
      TextFormField(
        controller: _name,
        autofillHints: const [AutofillHints.name],
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Name'),
        validator: (value) => Validators.required(value, 'your name'),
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
        isNew: true,
        onSubmitted: _submit,
        validator: Validators.newPassword,
      ),
      BusyButton(label: 'Create account', busy: _busy, onPressed: _submit),
      TextButton(
        onPressed: _busy ? null : () => context.pushReplacement('/sign-in'),
        child: const Text('I already have an account'),
      ),
    ],
  );
}
