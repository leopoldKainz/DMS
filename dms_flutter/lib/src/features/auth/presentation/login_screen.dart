import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/error_banner.dart';
import 'auth_controller.dart';
import 'widgets/auth_card.dart';

/// Sign-in screen matching `DMS.Web/src/pages/Login.tsx`.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.registeredUsername});

  final String? registeredUsername;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _busy = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(
      text: widget.registeredUsername ?? '',
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _failure = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).login(
            usernameOrEmail: _usernameController.text,
            password: _passwordController.text,
          );
      if (mounted) {
        context.go('/');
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
    final hasRegistered =
        widget.registeredUsername != null && widget.registeredUsername!.isNotEmpty;

    return AuthCard(
      title: 'Anmelden',
      intro: 'Melde dich an, um deine Dokumente zu sehen und neue hochzuladen.',
      footer: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Noch kein Konto? ',
            style: TextStyle(fontSize: 14, color: AppColors.bleistift),
          ),
          GestureDetector(
            onTap: () => context.go('/register'),
            child: const Text(
              'Registrieren',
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasRegistered) ...[
            const ErrorBanner(
              message: 'Konto angelegt. Du kannst dich jetzt anmelden.',
              accentColor: AppColors.mappe,
            ),
            const SizedBox(height: 16),
          ],
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _usernameController,
                  autofocus: !hasRegistered,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Benutzername oder E-Mail',
                  ),
                  validator: Validators.usernameOrEmail,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  autofocus: hasRegistered,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _busy ? null : _submit(),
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
                  validator: Validators.loginPassword,
                ),
                if (_failure != null) ...[
                  const SizedBox(height: 16),
                  ErrorBanner(message: _failure!),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Wird angemeldet …' : 'Anmelden'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
