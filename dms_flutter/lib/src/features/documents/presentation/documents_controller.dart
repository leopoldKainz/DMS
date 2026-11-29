import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/documents_api.dart';
import '../domain/document.dart';
import '../domain/document_sort.dart';

class DocumentsState {
  const DocumentsState({
    this.documents = const AsyncLoading(),
    this.searchQuery = '',
    this.typeFilter,
    this.sort = const DocumentSort(),
    this.actionError,
  });

  final AsyncValue<List<DocumentDto>> documents;
  final String searchQuery;
  final String? typeFilter;
  final DocumentSort sort;
  final String? actionError;

  List<DocumentDto> get _rawList => documents.valueOrNull ?? const [];

  List<TypeCount> get typeCounts => computeTypeCounts(_rawList);

  String? get activeTypeFilter {
    if (typeFilter == null) return null;
    final exists = typeCounts.any((c) => c.type == typeFilter);
    return exists ? typeFilter : null;
  }

  List<DocumentDto> get visibleDocuments {
    final active = activeTypeFilter;
    final filtered = active == null
        ? _rawList
        : _rawList.where((d) => d.type == active).toList();
    final sorted = [...filtered]..sort(sort.compare);
    return sorted;
  }

  DocumentsState copyWith({
    AsyncValue<List<DocumentDto>>? documents,
    String? searchQuery,
    Object? typeFilter = _sentinel,
    DocumentSort? sort,
    Object? actionError = _sentinel,
  }) {
    return DocumentsState(
      documents: documents ?? this.documents,
      searchQuery: searchQuery ?? this.searchQuery,
      typeFilter:
          typeFilter == _sentinel ? this.typeFilter : typeFilter as String?,
      sort: sort ?? this.sort,
      actionError:
          actionError == _sentinel ? this.actionError : actionError as String?,
    );
  }
}

const Object _sentinel = Object();

/// Validates picked files before uploading, matching `UploadField.tsx`.
String? validateUploadFiles(List<UploadFileInput> files) {
  if (files.isEmpty) return 'Keine Datei ausgewählt.';
  for (final file in files) {
    if (file.size <= 0) {
      return '${file.name} ist leer und wurde nicht hochgeladen.';
    }
    if (file.size > AppConfig.maxUploadBytes) {
      return '${file.name} ist größer als 50 MB und wurde nicht hochgeladen.';
    }
  }
  return null;
}

class DocumentsController extends Notifier<DocumentsState> {
  Timer? _debounce;
  int _requestId = 0;

  @override
  DocumentsState build() {
    ref.onDispose(() => _debounce?.cancel());

    final token = ref.watch(
      authControllerProvider.select((async) => async.valueOrNull?.token),
    );

    if (token == null) {
      return const DocumentsState(documents: AsyncData([]));
    }

    Future.microtask(() => _fetch(''));
    return const DocumentsState(documents: AsyncLoading());
  }

  Future<void> _fetch(String query) async {
    final currentId = ++_requestId;
    final api = ref.read(documentsApiProvider);
    final trimmed = query.trim();

    try {
      final docs = trimmed.isEmpty
          ? await api.listDocuments()
          : await api.searchDocuments(trimmed);
      if (currentId != _requestId) return;
      state = state.copyWith(
        documents: AsyncData(docs),
        actionError: null,
      );
    } catch (e, st) {
      if (currentId != _requestId) return;
      state = state.copyWith(
        documents: AsyncError(e, st),
      );
    }
  }

  Future<void> refresh() => _fetch(state.searchQuery);

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query, actionError: null);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _fetch(query);
    });
  }

  void setTypeFilter(String? type) {
    state = state.copyWith(typeFilter: type);
  }

  void toggleSort(DocumentSortKey key) {
    state = state.copyWith(sort: state.sort.toggled(key));
  }

  Future<void> deleteDocument(String id) async {
    state = state.copyWith(actionError: null);
    try {
      await ref.read(documentsApiProvider).deleteDocument(id);
      await _fetch(state.searchQuery);
    } catch (e) {
      state = state.copyWith(actionError: e.toString());
    }
  }

  Future<List<DocumentDto>> uploadFiles(
    List<UploadFileInput> files, {
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final created = await ref.read(documentsApiProvider).uploadDocuments(
          files,
          onSendProgress: onSendProgress,
        );
    await _fetch(state.searchQuery);
    return created;
  }
}

final documentsControllerProvider =
    NotifierProvider<DocumentsController, DocumentsState>(
  DocumentsController.new,
);
