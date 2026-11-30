import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// Dialog allowing users to configure the backend API URL (helpful for emulators).
Future<void> showServerSettingsDialog(BuildContext context, WidgetRef ref) async {
  final current = ref.read(apiBaseUrlProvider);
  final controller = TextEditingController(text: current);

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.papier,
        title: const Text('API-Server'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Standard für Android-Emulator: http://10.0.2.2:8080\n'
              'Standard für iOS-Simulator / Desktop: http://localhost:8080',
              style: TextStyle(fontSize: 13, color: AppColors.bleistift),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Basis-URL',
                hintText: 'http://10.0.2.2:8080',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(apiBaseUrlProvider.notifier).setBaseUrl(null);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: const Text('Standard'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () async {
              final value = controller.text.trim();
              await ref
                  .read(apiBaseUrlProvider.notifier)
                  .setBaseUrl(value.isEmpty ? null : value);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            child: const Text('Speichern'),
          ),
        ],
      );
    },
  );

  controller.dispose();
}
