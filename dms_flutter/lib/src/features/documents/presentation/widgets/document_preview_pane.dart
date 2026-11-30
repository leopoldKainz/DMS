import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../data/documents_api.dart';
import '../../domain/document.dart';
import '../document_detail_controller.dart';

enum _PreviewKind { pdf, rasterImage, svgImage }

const Map<String, _PreviewKind> _previewKinds = {
  'pdf': _PreviewKind.pdf,
  'png': _PreviewKind.rasterImage,
  'jpg': _PreviewKind.rasterImage,
  'jpeg': _PreviewKind.rasterImage,
  'gif': _PreviewKind.rasterImage,
  'webp': _PreviewKind.rasterImage,
  'svg': _PreviewKind.svgImage,
};

/// Inline document preview (PDF, raster images, SVG) + save/open action.
class DocumentPreviewPane extends ConsumerStatefulWidget {
  const DocumentPreviewPane({
    super.key,
    required this.document,
  });

  final DocumentDto document;

  @override
  ConsumerState<DocumentPreviewPane> createState() =>
      _DocumentPreviewPaneState();
}

class _DocumentPreviewPaneState extends ConsumerState<DocumentPreviewPane> {
  bool _downloading = false;
  String? _downloadError;

  Future<void> _downloadAndOpen() async {
    if (kIsWeb) {
      setState(() {
        _downloadError = 'Direktes Speichern wird im Browser nicht unterstützt.';
      });
      return;
    }

    setState(() {
      _downloading = true;
      _downloadError = null;
    });

    try {
      final cachedBytes =
          ref.read(documentFileBytesProvider(widget.document.id)).valueOrNull;
      final bytes = cachedBytes ??
          await ref
              .read(documentsApiProvider)
              .downloadDocumentBytes(widget.document.id);

      final dir = await getTemporaryDirectory();
      final sanitized =
          widget.document.fileName.replaceAll(RegExp(r'[/\\]'), '_');
      final file = File('${dir.path}/$sanitized');
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(file.path);
      if (!mounted) return;

      if (result.type == ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.document.fileName} gespeichert.')),
        );
      } else {
        setState(() {
          _downloadError =
              'Gespeichert unter ${file.path} (${result.message}).';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _downloadError = 'Download fehlgeschlagen: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final kind = _previewKinds[doc.type.toLowerCase()];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: AppColors.papier,
            border: Border(bottom: BorderSide(color: AppColors.linie)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  doc.fileName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.graphit,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _downloading ? null : _downloadAndOpen,
                icon: const Icon(Icons.download_outlined, size: 18),
                label: Text(_downloading ? 'Wird geladen …' : 'Herunterladen'),
              ),
            ],
          ),
        ),
        if (_downloadError != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: ErrorBanner(message: _downloadError!),
          ),
        Expanded(
          child: Container(
            color: AppColors.reiter,
            child: kind == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        doc.type.isEmpty
                            ? 'Für diese Datei gibt es keine Vorschau.'
                            : 'Für .${doc.type}-Dateien gibt es keine Vorschau.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.bleistift,
                        ),
                      ),
                    ),
                  )
                : _AsyncPreviewBody(document: doc, kind: kind),
          ),
        ),
      ],
    );
  }
}

class _AsyncPreviewBody extends ConsumerWidget {
  const _AsyncPreviewBody({
    required this.document,
    required this.kind,
  });

  final DocumentDto document;
  final _PreviewKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncBytes = ref.watch(documentFileBytesProvider(document.id));

    return asyncBytes.when(
      loading: () => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.mappe),
            SizedBox(height: 12),
            Text(
              'Vorschau wird geladen …',
              style: TextStyle(fontSize: 15, color: AppColors.bleistift),
            ),
          ],
        ),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ErrorBanner(
            message: 'Die Vorschau konnte nicht geladen werden: $err',
          ),
        ),
      ),
      data: (bytes) {
        switch (kind) {
          case _PreviewKind.pdf:
            return PdfViewer.data(
              bytes,
              sourceName: document.fileName,
            );
          case _PreviewKind.rasterImage:
            return InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                ),
              ),
            );
          case _PreviewKind.svgImage:
            return InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Center(
                child: SvgPicture.memory(
                  bytes,
                  fit: BoxFit.contain,
                ),
              ),
            );
        }
      },
    );
  }
}
