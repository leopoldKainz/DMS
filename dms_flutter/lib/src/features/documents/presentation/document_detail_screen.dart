import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/documents_api.dart';
import '../domain/document.dart';
import 'document_detail_controller.dart';
import 'documents_controller.dart';
import 'widgets/document_metadata_sheet.dart';
import 'widgets/document_preview_pane.dart';

/// Document detail & preview screen matching `DMS.Web/src/pages/DocumentDetail.tsx`.
class DocumentDetailScreen extends ConsumerStatefulWidget {
  const DocumentDetailScreen({
    super.key,
    required this.documentId,
  });

  final String documentId;

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  String? _deleteError;

  Future<void> _deleteDocument() async {
    setState(() => _deleteError = null);
    try {
      await ref.read(documentsApiProvider).deleteDocument(widget.documentId);
      await ref.read(documentsControllerProvider.notifier).refresh();
      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _deleteError = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final detailAsync = ref.watch(documentDetailProvider(widget.documentId));

    return AppScaffold(
      username: session?.username,
      leading: IconButton(
        tooltip: 'Zurück zu den Dokumenten',
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/');
          }
        },
        icon: const Icon(Icons.arrow_back),
      ),
      onLogout: () async {
        await ref.read(authControllerProvider.notifier).logout();
        if (context.mounted) context.go('/login');
      },
      body: detailAsync.when(
        loading: () => const Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.mappe,
                ),
              ),
              SizedBox(width: 12),
              Text(
                'Wird geladen …',
                style: TextStyle(fontSize: 15, color: AppColors.bleistift),
              ),
            ],
          ),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ErrorBanner(
                message:
                    '$err Prüfe die Adresse oder geh zurück zur Übersicht.',
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.go('/'),
                child: const Text('Zurück zu den Dokumenten'),
              ),
            ],
          ),
        ),
        data: (doc) => _DetailContent(
          document: doc,
          deleteError: _deleteError,
          onDelete: _deleteDocument,
        ),
      ),
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    required this.document,
    required this.deleteError,
    required this.onDelete,
  });

  final DocumentDto document;
  final String? deleteError;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 840;

        if (isWide) {
          return Column(
            children: [
              if (deleteError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: ErrorBanner(message: deleteError!),
                ),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: DocumentPreviewPane(document: document),
                    ),
                    Container(
                      width: 340,
                      decoration: const BoxDecoration(
                        color: AppColors.papier,
                        border: Border(
                          left: BorderSide(color: AppColors.linie),
                        ),
                      ),
                      child: DocumentMetadataSheet(
                        document: document,
                        onDelete: onDelete,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              if (deleteError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: ErrorBanner(message: deleteError!),
                ),
              Container(
                color: AppColors.papier,
                decoration: null,
                child: const TabBar(
                  labelColor: AppColors.mappe,
                  unselectedLabelColor: AppColors.bleistift,
                  indicatorColor: AppColors.mappe,
                  dividerColor: AppColors.linie,
                  tabs: [
                    Tab(text: 'Vorschau'),
                    Tab(text: 'Details'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    DocumentPreviewPane(document: document),
                    Container(
                      color: AppColors.papier,
                      child: DocumentMetadataSheet(
                        document: document,
                        onDelete: onDelete,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
