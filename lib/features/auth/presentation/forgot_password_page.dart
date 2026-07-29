import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components/nexa_button.dart';
import '../../../design_system/tokens/nexa_spacing.dart';
import '../application/auth_providers.dart';
import 'auth_scaffold.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  String? _message;
  var _isError = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _message = null);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .sendPasswordReset(_emailController.text);
      if (mounted) {
        setState(() {
          _isError = false;
          _message =
              'Si un compte correspond à cet email, un lien a été envoyé.';
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return AuthScaffold(
      title: 'Mot de passe oublié',
      subtitle: 'Nous vous enverrons un lien sécurisé de réinitialisation.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                return email.contains('@') &&
                        email.split('@').last.contains('.')
                    ? null
                    : 'Saisissez une adresse email valide.';
              },
            ),
            if (_message != null) ...[
              const SizedBox(height: NexaSpacing.md),
              Text(
                _message!,
                style: TextStyle(
                  color: _isError
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: NexaSpacing.lg),
            NexaButton(
              label: isLoading ? 'Envoi…' : 'Envoyer le lien',
              onPressed: isLoading ? null : _submit,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}
