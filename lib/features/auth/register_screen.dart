import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/app_user.dart';
import 'auth_controller.dart';
import 'widgets/auth_widgets.dart';

/// Cadastro. É a primeira tela quando ainda não existe nenhuma conta no
/// aparelho. Só nome, e-mail e senha são obrigatórios; empresa e cargo
/// ficam num bloco opcional e podem ser preenchidos depois no perfil.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _company = TextEditingController();
  final _jobTitle = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _withCompany = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _phone,
      _company,
      _jobTitle,
      _password,
      _confirm,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ref
        .read(authControllerProvider.notifier)
        .register(
          profile: ProfileData(
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: optionalText(_phone),
            companyName: _withCompany ? optionalText(_company) : null,
            jobTitle: _withCompany ? optionalText(_jobTitle) : null,
          ),
          password: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final firstTime = !authState.hasAccount;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (firstTime) {
          await confirmAndExitApp(context);
        } else {
          context.go('/login');
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthHeader(
                      title: firstTime ? 'Vamos começar!' : 'Criar conta',
                      subtitle: firstTime
                          ? 'Crie sua conta para usar o app. '
                                'Leva menos de um minuto.'
                          : 'Preencha seus dados para criar uma nova conta',
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Seu nome',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => validateRequired(v, 'Informe seu nome'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.alternate_email),
                      ),
                      validator: validateEmail,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Telefone / WhatsApp (opcional)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          SwitchListTile(
                            value: _withCompany,
                            onChanged: (v) => setState(() => _withCompany = v),
                            secondary: const Icon(Icons.business_outlined),
                            title: const Text('Compro por uma empresa'),
                            subtitle: const Text(
                              'Opcional — dá para incluir depois no perfil',
                            ),
                          ),
                          if (_withCompany)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: Column(
                                children: [
                                  TextFormField(
                                    controller: _company,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: const InputDecoration(
                                      labelText: 'Empresa',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _jobTitle,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: const InputDecoration(
                                      labelText: 'Cargo / função',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _password,
                      textInputAction: TextInputAction.next,
                      validator: validateNewPassword,
                    ),
                    const SizedBox(height: 14),
                    PasswordField(
                      controller: _confirm,
                      label: 'Confirmar senha',
                      validator: (v) =>
                          v != _password.text ? 'As senhas não conferem' : null,
                      onSubmitted: (_) => _submit(),
                    ),
                    if (authState.errorMessage != null &&
                        authState.errorMessage!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        authState.errorMessage!,
                        style: TextStyle(color: context.cs.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: authState.isLoading ? null : _submit,
                      child: authState.isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.cs.onPrimary,
                              ),
                            )
                          : const Text('Criar conta'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Já tem conta?',
                          style: TextStyle(color: context.appColors.muted),
                        ),
                        TextButton(
                          onPressed: () {
                            ref
                                .read(authControllerProvider.notifier)
                                .clearError();
                            context.go('/login');
                          },
                          child: const Text('Entrar'),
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
