import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Left-bordered status or error callout matching `DMS.Web`'s `border-l-4` alert banners.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.accentColor = AppColors.typRot,
  });

  final String message;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.papier,
        border: Border(
          left: BorderSide(color: accentColor, width: 4),
          top: const BorderSide(color: AppColors.linie),
          right: const BorderSide(color: AppColors.linie),
          bottom: const BorderSide(color: AppColors.linie),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 14,
          color: AppColors.graphit,
        ),
      ),
    );
  }
}
