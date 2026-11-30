import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/server_settings_dialog.dart';

/// Shared paper-card authentication layout matching `DMS.Web/src/components/AuthLayout.tsx`.
class AuthCard extends ConsumerWidget {
  const AuthCard({
    super.key,
    required this.title,
    required this.intro,
    required this.child,
    required this.footer,
  });

  final String title;
  final String intro;
  final Widget child;
  final Widget footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DMS'),
        actions: [
          IconButton(
            tooltip: 'API-Server konfigurieren',
            onPressed: () => showServerSettingsDialog(context, ref),
            icon: const Icon(Icons.dns_outlined, size: 20),
            color: AppColors.bleistift,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      color: AppColors.graphit,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    intro,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: AppColors.bleistift,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: child,
                    ),
                  ),
                  const SizedBox(height: 20),
                  footer,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
