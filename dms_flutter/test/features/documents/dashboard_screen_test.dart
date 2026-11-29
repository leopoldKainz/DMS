import 'dart:convert';

import 'package:dms_flutter/src/app.dart';
import 'package:dms_flutter/src/core/config/app_config.dart';
import 'package:dms_flutter/src/features/auth/data/auth_api.dart';
import 'package:dms_flutter/src/features/auth/domain/user.dart';
import 'package:dms_flutter/src/features/documents/data/documents_api.dart';
import 'package:dms_flutter/src/features/documents/domain/document.dart';
import 'package:dms_flutter/src/features/documents/presentation/widgets/document_type_tabs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthApi extends Mock implements AuthApi {}

class _MockDocumentsApi extends Mock implements DocumentsApi {}

void main() {
  testWidgets('DashboardScreen lists, filters by type tab, searches, and deletes',
      (tester) async {
    final futureExpiry =
        DateTime.now().toUtc().add(const Duration(hours: 2)).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'dms.session': jsonEncode({
        'token': 'valid-token',
        'expiresAt': futureExpiry,
        'username': 'alice',
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    final mockAuthApi = _MockAuthApi();
    final mockDocsApi = _MockDocumentsApi();

    when(() => mockAuthApi.getMe()).thenAnswer(
      (_) async => UserDto(
        id: 'u1',
        username: 'alice',
        email: 'alice@example.com',
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    );

    final docs = [
      DocumentDto(
        id: 'd1',
        name: 'Vertrag',
        type: 'pdf',
        size: 2048,
        createdAt: DateTime.utc(2026, 5, 1, 10, 0),
        ocrStatus: OcrStatus.done,
      ),
      DocumentDto(
        id: 'd2',
        name: 'Foto',
        type: 'png',
        size: 4096,
        createdAt: DateTime.utc(2026, 5, 2, 12, 0),
        ocrStatus: OcrStatus.pending,
      ),
    ];

    when(() => mockDocsApi.listDocuments()).thenAnswer((_) async => docs);
    when(() => mockDocsApi.searchDocuments('Vertrag'))
        .thenAnswer((_) async => [docs.first]);
    when(() => mockDocsApi.deleteDocument('d2')).thenAnswer((_) async {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authApiProvider.overrideWithValue(mockAuthApi),
          documentsApiProvider.overrideWithValue(mockDocsApi),
        ],
        child: const DmsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vertrag'), findsOneWidget);
    expect(find.text('Foto'), findsOneWidget);

    // Filter by .pdf register tab.
    await tester.tap(
      find.descendant(
        of: find.byType(DocumentTypeTabs),
        matching: find.text('.pdf'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vertrag'), findsOneWidget);
    expect(find.text('Foto'), findsNothing);

    // Switch back to Alle.
    await tester.tap(find.text('Alle'));
    await tester.pumpAndSettle();
    expect(find.text('Foto'), findsOneWidget);

    // Delete 'Foto' via inline confirmation.
    await tester.tap(find.byTooltip('Löschen').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();
    verify(() => mockDocsApi.deleteDocument('d2')).called(1);

    // Debounced search triggers searchDocuments.
    await tester.enterText(
      find.widgetWithText(TextField, 'Nach Namen suchen'),
      'Vertrag',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    verify(() => mockDocsApi.searchDocuments('Vertrag')).called(1);
  });
}
