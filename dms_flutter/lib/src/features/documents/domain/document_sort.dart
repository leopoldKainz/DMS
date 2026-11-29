import 'document.dart';

enum DocumentSortKey {
  name('Name'),
  type('Typ'),
  size('Größe'),
  createdAt('Hinzugefügt');

  const DocumentSortKey(this.label);

  final String label;
}

enum SortDirection { asc, desc }

/// Sorting state matching `DMS.Web/src/components/DocumentsTable.tsx`.
class DocumentSort {
  const DocumentSort({
    this.key = DocumentSortKey.createdAt,
    this.direction = SortDirection.desc,
  });

  final DocumentSortKey key;
  final SortDirection direction;

  DocumentSort toggled(DocumentSortKey targetKey) {
    if (key == targetKey) {
      return DocumentSort(
        key: targetKey,
        direction: direction == SortDirection.asc
            ? SortDirection.desc
            : SortDirection.asc,
      );
    }
    final defaultDir =
        (targetKey == DocumentSortKey.name || targetKey == DocumentSortKey.type)
            ? SortDirection.asc
            : SortDirection.desc;
    return DocumentSort(key: targetKey, direction: defaultDir);
  }

  int compare(DocumentDto a, DocumentDto b) {
    final dir = direction == SortDirection.asc ? 1 : -1;
    switch (key) {
      case DocumentSortKey.size:
        return a.size.compareTo(b.size) * dir;
      case DocumentSortKey.createdAt:
        return a.createdAt.compareTo(b.createdAt) * dir;
      case DocumentSortKey.name:
        return a.name.toLowerCase().compareTo(b.name.toLowerCase()) * dir;
      case DocumentSortKey.type:
        return a.type.toLowerCase().compareTo(b.type.toLowerCase()) * dir;
    }
  }
}

/// Extension count entry for filter tabs.
class TypeCount {
  const TypeCount({
    required this.type,
    required this.count,
  });

  final String type;
  final int count;
}

/// Groups documents by lowercase/raw extension, sorted by count desc then name asc.
List<TypeCount> computeTypeCounts(List<DocumentDto> documents) {
  final map = <String, int>{};
  for (final doc in documents) {
    map[doc.type] = (map[doc.type] ?? 0) + 1;
  }
  final counts = map.entries
      .map((e) => TypeCount(type: e.key, count: e.value))
      .toList();
  counts.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    if (byCount != 0) return byCount;
    return a.type.toLowerCase().compareTo(b.type.toLowerCase());
  });
  return counts;
}
