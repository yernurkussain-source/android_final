import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth_cubit.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_header.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().register(
      _name.text,
      _email.text,
      _password.text,
      _confirm.text,
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint,
    IconData icon, {
    required bool enabled,
    bool obscure = false,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      keyboardType: keyboard,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  content: Text(state.message),
                ),
              );
          }
        },
        builder: (context, state) {
          final loading = state is AuthLoading;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthHeader(
                      title: 'Create account',
                      subtitle:
                          'Your account is stored on this device (SQLite).',
                    ),
                    const SizedBox(height: 24),
                    _field(
                      _name,
                      'Name',
                      Icons.person_outline,
                      enabled: !loading,
                    ),
                    _field(
                      _email,
                      'Email',
                      Icons.mail_outline,
                      enabled: !loading,
                      keyboard: TextInputType.emailAddress,
                    ),
                    _field(
                      _password,
                      'Password (6+ characters)',
                      Icons.lock_outline,
                      enabled: !loading,
                      obscure: true,
                    ),
                    _field(
                      _confirm,
                      'Repeat password',
                      Icons.lock_reset,
                      enabled: !loading,
                      obscure: true,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 52,
                      child: loading
                          ? const Center(child: CircularProgressIndicator())
                          : FilledButton(
                              onPressed: _submit,
                              child: const Text('Sign up'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
