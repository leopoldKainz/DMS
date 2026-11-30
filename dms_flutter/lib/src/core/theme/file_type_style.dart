import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Visual styling for a document file extension, matching `DMS.Web/src/lib/fileTypes.ts`.
class FileTypeStyle {
  const FileTypeStyle({
    required this.color,
    required this.ink,
  });

  final Color color;
  final Color ink;

  static const _groups = <(List<String>, FileTypeStyle)>[
    (
      ['pdf'],
      FileTypeStyle(color: AppColors.typRot, ink: Colors.white),
    ),
    (
      ['doc', 'docx', 'odt', 'rtf', 'txt', 'md'],
      FileTypeStyle(color: AppColors.typBlau, ink: Colors.white),
    ),
    (
      ['xls', 'xlsx', 'ods', 'csv'],
      FileTypeStyle(color: AppColors.typGruen, ink: Colors.white),
    ),
    (
      ['png', 'jpg', 'jpeg', 'gif', 'svg', 'webp', 'heic'],
      FileTypeStyle(color: AppColors.typOcker, ink: AppColors.graphit),
    ),
  ];

  static const _fallback = FileTypeStyle(
    color: AppColors.typGrau,
    ink: AppColors.graphit,
  );

  static FileTypeStyle forType(String type) {
    final normalized = type.toLowerCase();
    for (final (types, style) in _groups) {
      if (types.contains(normalized)) return style;
    }
    return _fallback;
  }
}
