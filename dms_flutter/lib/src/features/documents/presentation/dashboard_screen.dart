import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/server_settings_dialog.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/document_sort.dart';
import 'documents_controller.dart';
import 'widgets/document_list_tile.dart';
import 'widgets/document_type_tabs.dart';
import 'widgets/upload_sheet.dart';

/// Main documents overview screen matching `DMS.Web/src/pages/Dashboard.tsx`.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).valueOrNull;
    final state = ref.watch(documentsControllerProvider);
    final controller = ref.read(documentsControllerProvider.notifier);

    final visible = state.visibleDocuments;
    final counts = state.typeCounts;
    final totalCount = state.documents.valueOrNull?.length ?? 0;

    return AppScaffold(
      username: session?.username,
      onOpenServerSettings: () => showServerSettingsDialog(context, ref),
      onLogout: () async {
        await ref.read(authControllerProvider.notifier).logout();
        if (context.mounted) context.go('/login');
      },
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.mappe,
        foregroundColor: Colors.white,
        onPressed: () => showUploadSheet(context),
        icon: const Icon(Icons.upload_file),
        label: const Text('Hochladen'),
      ),
      body: RefreshIndicator(
        color: AppColors.mappe,
        onRefresh: controller.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dokumente',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                        color: AppColors.graphit,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Deine eigenen und alle, die mit dir geteilt wurden.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.bleistift,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onChanged: controller.setSearchQuery,
                            decoration: InputDecoration(
                              hintText: 'Nach Namen suchen',
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.bleistift,
                              ),
                              suffixIcon: state.searchQuery.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Suche leeren',
                                      onPressed: () {
                                        _searchController.clear();
                                        controller.setSearchQuery('');
                                      },
                                      icon: const Icon(Icons.clear, size: 18),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _SortMenuButton(
                          sort: state.sort,
                          onSelect: controller.toggleSort,
                        ),
                      ],
                    ),
                    if (state.actionError != null) ...[
                      const SizedBox(height: 12),
                      ErrorBanner(message: state.actionError!),
                    ],
                    if (state.documents.hasError) ...[
                      const SizedBox(height: 12),
                      ErrorBanner(message: state.documents.error.toString()),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: DocumentTypeTabs(
                total: totalCount,
                counts: counts,
                activeType: state.activeTypeFilter,
                onSelect: controller.setTypeFilter,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              sliver: SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.papier,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(6),
                      bottomRight: Radius.circular(6),
                      topRight: Radius.circular(6),
                    ),
                    border: Border.all(color: AppColors.linie),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: state.documents.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                      child: Row(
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
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.bleistift,
                            ),
                          ),
                        ],
                      ),
                    ),
                    error: (_, _) => const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 28),
                      child: Text(
                        'Dokumente konnten nicht geladen werden. Ziehe nach unten, um es erneut zu versuchen.',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.bleistift,
                        ),
                      ),
                    ),
                    data: (_) {
                      if (visible.isEmpty) {
                        final trimmed = state.searchQuery.trim();
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 32,
                          ),
                          child: Text(
                            trimmed.isNotEmpty
                                ? 'Kein Dokument passt zu „$trimmed“.'
                                : 'Noch keine Dokumente. Tippe auf Hochladen, um die erste Datei abzulegen.',
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.bleistift,
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          for (final doc in visible)
                            DocumentListTile(
                              key: ValueKey(doc.id),
                              document: doc,
                              onTap: () => context.push('/documents/${doc.id}'),
                              onDelete: () => controller.deleteDocument(doc.id),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortMenuButton extends StatelessWidget {
  const _SortMenuButton({
    required this.sort,
    required this.onSelect,
  });

  final DocumentSort sort;
  final ValueChanged<DocumentSortKey> onSelect;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<DocumentSortKey>(
      tooltip: 'Sortieren',
      color: AppColors.papier,
      onSelected: onSelect,
      itemBuilder: (context) => DocumentSortKey.values.map((key) {
        final isSelected = sort.key == key;
        final arrow = sort.direction == SortDirection.asc ? '↑' : '↓';
        return PopupMenuItem<DocumentSortKey>(
          value: key,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                key.label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppColors.mappe : AppColors.graphit,
                ),
              ),
              if (isSelected)
                Text(
                  arrow,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.mappe,
                  ),
                ),
            ],
          ),
        );
      }).toList(),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.papier,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.linie),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sort, size: 20, color: AppColors.bleistift),
          ],
        ),
      ),
    );
  }
}
