import 'package:dms_flutter/src/app.dart';
import 'package:dms_flutter/src/core/config/app_config.dart';
import 'package:dms_flutter/src/features/auth/data/auth_api.dart';
import 'package:dms_flutter/src/features/auth/domain/login_request.dart';
import 'package:dms_flutter/src/features/auth/domain/login_response.dart';
import 'package:dms_flutter/src/features/auth/domain/user.dart';
import 'package:dms_flutter/src/features/documents/data/documents_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthApi extends Mock implements AuthApi {}

class _MockDocumentsApi extends Mock implements DocumentsApi {}

void main() {
  setUpAll(() {
    registerFallbackValue(const LoginRequest(usernameOrEmail: '', password: ''));
  });

  testWidgets('LoginScreen validates empty fields and signs in on valid submit',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final mockAuthApi = _MockAuthApi();
    final mockDocsApi = _MockDocumentsApi();

    when(() => mockAuthApi.login(any())).thenAnswer(
      (_) async => LoginResponse(
        token: 'jwt-token',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        user: UserDto(
          id: 'u1',
          username: 'alice',
          email: 'alice@example.com',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      ),
    );
    when(() => mockDocsApi.listDocuments()).thenAnswer((_) async => []);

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

    expect(find.text('Anmelden'), findsWidgets);

    // Empty submit triggers client-side validation messages.
    await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Benutzername oder E-Mail fehlt.'), findsOneWidget);
    expect(find.text('Passwort fehlt.'), findsOneWidget);

    // Enter valid credentials and submit.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Benutzername oder E-Mail'),
      'alice',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Passwort'),
      'secret123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
    await tester.pumpAndSettle();

    verify(() => mockAuthApi.login(any())).called(1);
    expect(find.text('Dokumente'), findsOneWidget);
    expect(find.text('alice'), findsOneWidget);
  });
}
