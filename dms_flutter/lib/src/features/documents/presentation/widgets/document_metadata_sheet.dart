import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../domain/document.dart';
import '../../domain/document_user.dart';
import '../document_detail_controller.dart';

/// Metadata & collaborator summary matching `DMS.Web/src/components/DocumentInfo.tsx`.
class DocumentMetadataSheet extends ConsumerStatefulWidget {
  const DocumentMetadataSheet({
    super.key,
    required this.document,
    required this.onDelete,
  });

  final DocumentDto document;
  final Future<void> Function() onDelete;

  @override
  ConsumerState<DocumentMetadataSheet> createState() =>
      _DocumentMetadataSheetState();
}

class _DocumentMetadataSheetState extends ConsumerState<DocumentMetadataSheet> {
  bool _confirmingDelete = false;
  bool _deleting = false;

  String _displayName(DocumentUserDto user, String? currentUsername) {
    final name = user.username ?? 'Unbekannt';
    if (currentUsername != null && user.username == currentUsername) {
      return '$name (du)';
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final usersAsync = ref.watch(documentUsersProvider(doc.id));
    final currentUsername =
        ref.watch(authControllerProvider).valueOrNull?.username;

    final ownerText = usersAsync.when(
      loading: () => '…',
      error: (_, _) => 'Nicht verfügbar',
      data: (users) {
        final owner = users
            .where((u) => u.permission == DocumentPermission.owner)
            .firstOrNull;
        return owner != null
            ? _displayName(owner, currentUsername)
            : 'Unbekannt';
      },
    );

    final sharedUsers = usersAsync.valueOrNull
            ?.where((u) => u.permission != DocumentPermission.owner)
            .toList() ??
        const <DocumentUserDto>[];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          doc.name,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            height: 1.2,
            color: AppColors.graphit,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.linie),
              bottom: BorderSide(color: AppColors.linie),
            ),
          ),
          child: Column(
            children: [
              _MetadataRow(
                label: 'Typ',
                value: doc.type.isEmpty ? 'Datei' : '.${doc.type}',
              ),
              if (doc.metadata.contentType != null &&
                  doc.metadata.contentType!.isNotEmpty)
                _MetadataRow(
                  label: 'Format',
                  value: doc.metadata.contentType!,
                ),
              if (doc.metadata.pageCount != null)
                _MetadataRow(
                  label: 'Seiten',
                  value: '${doc.metadata.pageCount}',
                ),
              _MetadataRow(
                label: 'Größe',
                value: Formatters.formatSize(doc.size),
              ),
              _MetadataRow(
                label: 'Hinzugefügt',
                value: Formatters.formatDateLong(doc.createdAt),
              ),
              if (doc.ocrStatus != null)
                _MetadataRow(
                  label: 'Texterkennung',
                  value: doc.ocrStatus!.label,
                  valueColor: _ocrColor(doc.ocrStatus!),
                ),
              if (doc.updatedOn != null)
                _MetadataRow(
                  label: 'Geändert',
                  value: Formatters.formatDateLong(doc.updatedOn!),
                ),
              _MetadataRow(
                label: 'Besitzer',
                value: ownerText,
                showTopBorder: true,
              ),
              if (sharedUsers.isNotEmpty)
                _MetadataRow(
                  label: 'Geteilt mit',
                  value: sharedUsers
                      .map((u) => _displayName(u, currentUsername))
                      .join(', '),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (_confirmingDelete)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Dieses Dokument endgültig löschen?',
                style: TextStyle(fontSize: 15, color: AppColors.graphit),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _deleting
                          ? null
                          : () => setState(() => _confirmingDelete = false),
                      child: const Text('Behalten'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.typRot,
                      ),
                      onPressed: _deleting
                          ? null
                          : () async {
                              setState(() => _deleting = true);
                              await widget.onDelete();
                              if (mounted) setState(() => _deleting = false);
                            },
                      child: Text(_deleting ? 'Wird gelöscht …' : 'Löschen'),
                    ),
                  ),
                ],
              ),
            ],
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.typRot,
                padding: EdgeInsets.zero,
              ),
              onPressed: () => setState(() => _confirmingDelete = true),
              child: const Text('Dokument löschen'),
            ),
          ),
      ],
    );
  }

  Color _ocrColor(OcrStatus status) {
    switch (status) {
      case OcrStatus.done:
        return AppColors.mappe;
      case OcrStatus.failed:
        return AppColors.typRot;
      case OcrStatus.pending:
      case OcrStatus.processing:
        return AppColors.bleistift;
    }
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.showTopBorder = true,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool showTopBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: showTopBorder
            ? const Border(top: BorderSide(color: AppColors.linie))
            : null,
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.bleistift,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                color: valueColor ?? AppColors.graphit,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
