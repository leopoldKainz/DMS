import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/file_type_style.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/document.dart';

/// Document row/card with a colored left file-type stripe and inline delete confirmation.
class DocumentListTile extends StatefulWidget {
  const DocumentListTile({
    super.key,
    required this.document,
    required this.onTap,
    required this.onDelete,
  });

  final DocumentDto document;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  State<DocumentListTile> createState() => _DocumentListTileState();
}

class _DocumentListTileState extends State<DocumentListTile> {
  bool _confirmingDelete = false;

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final style = FileTypeStyle.forType(doc.type);

    return Material(
      color: AppColors.papier,
      child: InkWell(
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: style.color, width: 4),
              bottom: const BorderSide(color: AppColors.linie),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.graphit,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              doc.type.isEmpty ? 'Datei' : '.${doc.type}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.bleistift,
                              ),
                            ),
                            Text(
                              Formatters.formatSize(doc.size),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.bleistift,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              Formatters.formatDateShort(doc.createdAt),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.bleistift,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (doc.ocrStatus != null)
                              _OcrBadge(status: doc.ocrStatus!),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_confirmingDelete)
                    IconButton(
                      tooltip: 'Löschen',
                      onPressed: () => setState(() => _confirmingDelete = true),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: AppColors.bleistift,
                    ),
                ],
              ),
              if (_confirmingDelete) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () =>
                          setState(() => _confirmingDelete = false),
                      child: const Text('Behalten'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.typRot,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () {
                        setState(() => _confirmingDelete = false);
                        widget.onDelete();
                      },
                      child: const Text('Löschen'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OcrBadge extends StatelessWidget {
  const _OcrBadge({required this.status});

  final OcrStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color;
    switch (status) {
      case OcrStatus.done:
        color = AppColors.mappe;
      case OcrStatus.failed:
        color = AppColors.typRot;
      case OcrStatus.pending:
      case OcrStatus.processing:
        color = AppColors.bleistift;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'OCR: ${status.label}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}
