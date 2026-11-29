import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Top navigation bar shared by authenticated pages, matching `AppShell.tsx`.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.username,
    this.onLogout,
    this.onOpenServerSettings,
    this.floatingActionButton,
    this.leading,
  });

  final Widget body;
  final String? username;
  final VoidCallback? onLogout;
  final VoidCallback? onOpenServerSettings;
  final Widget? floatingActionButton;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: leading,
        title: const Text('DMS'),
        actions: [
          if (username != null && username!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Text(
                  username!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.bleistift,
                  ),
                ),
              ),
            ),
          if (onOpenServerSettings != null)
            IconButton(
              tooltip: 'API-Adresse konfigurieren',
              onPressed: onOpenServerSettings,
              icon: const Icon(Icons.dns_outlined, size: 20),
              color: AppColors.bleistift,
            ),
          if (onLogout != null)
            TextButton(
              onPressed: onLogout,
              child: const Text('Abmelden'),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: body,
      floatingActionButton: floatingActionButton,
    );
  }
}
