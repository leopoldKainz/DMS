import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/file_type_style.dart';
import '../../domain/document_sort.dart';

/// Horizontal file-type register tabs matching `DMS.Web/src/components/RegisterTabs.tsx`.
class DocumentTypeTabs extends StatelessWidget {
  const DocumentTypeTabs({
    super.key,
    required this.total,
    required this.counts,
    required this.activeType,
    required this.onSelect,
  });

  final int total;
  final List<TypeCount> counts;
  final String? activeType;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: counts.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _RegisterTab(
              label: 'Alle',
              count: total,
              accentColor: AppColors.graphit,
              selected: activeType == null,
              onTap: () => onSelect(null),
            );
          }
          final item = counts[index - 1];
          return _RegisterTab(
            label: '.${item.type}',
            count: item.count,
            accentColor: FileTypeStyle.forType(item.type).color,
            selected: activeType == item.type,
            onTap: () => onSelect(item.type),
          );
        },
      ),
    );
  }
}

class _RegisterTab extends StatelessWidget {
  const _RegisterTab({
    required this.label,
    required this.count,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(top: Radius.circular(6));

    return ClipRRect(
      borderRadius: radius,
      child: Material(
        color: selected ? AppColors.papier : AppColors.reiter,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppColors.linie),
                right: BorderSide(color: AppColors.linie),
              ),
            ),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 3, color: accentColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: selected
                                  ? AppColors.graphit
                                  : AppColors.bleistift,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$count',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.bleistift,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 1,
                    color: selected ? AppColors.papier : AppColors.linie,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
