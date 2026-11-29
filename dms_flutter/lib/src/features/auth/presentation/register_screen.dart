import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/error_banner.dart';
import 'auth_controller.dart';
import 'widgets/auth_card.dart';

/// Registration screen matching `DMS.Web/src/pages/Register.tsx`.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _busy = false;
  String? _failure;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _failure = null;
    });

    try {
      final user = await ref.read(authControllerProvider.notifier).register(
            username: _usernameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (mounted) {
        final registered = user.username ?? _usernameController.text.trim();
        context.go(
          Uri(path: '/login', queryParameters: {'registered': registered})
              .toString(),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _failure = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      title: 'Registrieren',
      intro:
          'Lege ein Konto an. Danach kannst du dich anmelden und Dokumente verwalten.',
      footer: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Schon registriert? ',
            style: TextStyle(fontSize: 14, color: AppColors.bleistift),
          ),
          GestureDetector(
            onTap: () => context.go('/login'),
            child: const Text(
              'Anmelden',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.mappe,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _usernameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Benutzername'),
              validator: Validators.username,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'E-Mail'),
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Passwort',
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Passwort anzeigen'
                      : 'Passwort verbergen',
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: Validators.registerPassword,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _busy ? null : _submit(),
              decoration: const InputDecoration(
                labelText: 'Passwort wiederholen',
              ),
              validator: (value) =>
                  Validators.confirmPassword(value, _passwordController.text),
            ),
            if (_failure != null) ...[
              const SizedBox(height: 16),
              ErrorBanner(message: _failure!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Wird angelegt …' : 'Konto anlegen'),
            ),
          ],
        ),
      ),
    );
  }
}
