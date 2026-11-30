import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../data/documents_api.dart';
import '../documents_controller.dart';

/// Opens a modal bottom sheet for selecting and uploading one or more documents.
Future<void> showUploadSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.papier,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (_) => const _UploadSheet(),
  );
}

class _UploadSheet extends ConsumerStatefulWidget {
  const _UploadSheet();

  @override
  ConsumerState<_UploadSheet> createState() => _UploadSheetState();
}

class _UploadSheetState extends ConsumerState<_UploadSheet> {
  List<UploadFileInput> _selectedFiles = const [];
  bool _busy = false;
  double? _progress;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _pickFiles() async {
    final picked = await FilePicker.pickFiles();
    if (picked.isEmpty) return;

    final inputs = <UploadFileInput>[];
    for (final file in picked) {
      final path = file.path;
      final size = file.lengthSync() ?? (await file.length()) ?? 0;
      final bytes = path == null ? await file.readAsBytes() : null;
      inputs.add(
        UploadFileInput(
          name: file.name,
          size: size,
          path: path,
          bytes: bytes,
        ),
      );
    }

    final problem = validateUploadFiles(inputs);
    if (!mounted) return;
    setState(() {
      if (problem != null) {
        _statusMessage = problem;
        _isError = true;
        _selectedFiles = const [];
      } else {
        _statusMessage = null;
        _isError = false;
        _selectedFiles = inputs;
      }
    });
  }

  Future<void> _upload() async {
    final problem = validateUploadFiles(_selectedFiles);
    if (problem != null) {
      setState(() {
        _statusMessage = problem;
        _isError = true;
      });
      return;
    }

    setState(() {
      _busy = true;
      _progress = 0;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final created = await ref
          .read(documentsControllerProvider.notifier)
          .uploadFiles(
            _selectedFiles,
            onSendProgress: (sent, total) {
              if (!mounted || total <= 0) return;
              setState(() => _progress = sent / total);
            },
          );
      if (!mounted) return;

      final message = created.length == 1
          ? '${created.first.name} hochgeladen.'
          : '${created.length} Dateien hochgeladen.';
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Hochladen fehlgeschlagen: $e';
        _isError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Dokumente hochladen',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.graphit,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Bis zu 50 MB pro Datei',
              style: TextStyle(fontSize: 13, color: AppColors.bleistift),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickFiles,
              icon: const Icon(Icons.attach_file),
              label: Text(
                _selectedFiles.isEmpty
                    ? 'Dateien auswählen'
                    : '${_selectedFiles.length} Datei(en) ausgewählt – ändern',
              ),
            ),
            if (_selectedFiles.isNotEmpty) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 160),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _selectedFiles.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final file = _selectedFiles[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.insert_drive_file_outlined,
                            size: 18,
                            color: AppColors.bleistift,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              file.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Formatters.formatSize(file.size),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.bleistift,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            if (_busy && _progress != null) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: _progress,
                color: AppColors.mappe,
                backgroundColor: AppColors.reiter,
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              ErrorBanner(
                message: _statusMessage!,
                accentColor: _isError ? AppColors.typRot : AppColors.mappe,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy || _selectedFiles.isEmpty ? null : _upload,
              child: Text(_busy ? 'Wird hochgeladen …' : 'Hochladen'),
            ),
          ],
        ),
      ),
    );
  }
}
