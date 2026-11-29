import 'package:dio/dio.dart';
import 'package:dms_flutter/src/core/config/app_config.dart';
import 'package:dms_flutter/src/core/network/api_exception.dart';
import 'package:dms_flutter/src/core/utils/formatters.dart';
import 'package:dms_flutter/src/core/utils/validators.dart';
import 'package:dms_flutter/src/features/documents/data/documents_api.dart';
import 'package:dms_flutter/src/features/documents/domain/document.dart';
import 'package:dms_flutter/src/features/documents/domain/document_sort.dart';
import 'package:dms_flutter/src/features/documents/presentation/documents_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('username enforces non-empty and max length 20', () {
      expect(Validators.username(''), 'Benutzername fehlt.');
      expect(Validators.username('   '), 'Benutzername fehlt.');
      expect(Validators.username('a' * 21), 'Höchstens 20 Zeichen.');
      expect(Validators.username('alice'), isNull);
    });

    test('email enforces format and max length 50', () {
      expect(Validators.email(''), 'E-Mail fehlt.');
      expect(Validators.email('not-an-email'), 'Keine gültige E-Mail-Adresse.');
      expect(Validators.email('${'a' * 46}@x.at'), 'Höchstens 50 Zeichen.');
      expect(Validators.email('alice@example.com'), isNull);
    });

    test('registerPassword and confirmPassword enforce min length 6 and match', () {
      expect(Validators.registerPassword(''), 'Passwort fehlt.');
      expect(Validators.registerPassword('12345'), 'Mindestens 6 Zeichen.');
      expect(Validators.registerPassword('123456'), isNull);
      expect(
        Validators.confirmPassword('different', '123456'),
        'Passwörter stimmen nicht überein.',
      );
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });
  });

  group('Formatters', () {
    test('formatSize formats bytes cleanly', () {
      expect(Formatters.formatSize(0), '0 B');
      expect(Formatters.formatSize(512), '512 B');
      expect(Formatters.formatSize(1024), '1.0 KB');
      expect(Formatters.formatSize(1536), '1.5 KB');
      expect(Formatters.formatSize(1024 * 1024), '1.0 MB');
    });
  });

  group('DocumentSort & TypeCounts', () {
    final docA = DocumentDto(
      id: '1',
      name: 'Alpha',
      type: 'pdf',
      size: 100,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final docB = DocumentDto(
      id: '2',
      name: 'Beta',
      type: 'png',
      size: 500,
      createdAt: DateTime.utc(2026, 1, 2),
    );
    final docC = DocumentDto(
      id: '3',
      name: 'Gamma',
      type: 'pdf',
      size: 300,
      createdAt: DateTime.utc(2026, 1, 3),
    );

    test('toggling sort matches web table defaults', () {
      const initial = DocumentSort();
      expect(initial.key, DocumentSortKey.createdAt);
      expect(initial.direction, SortDirection.desc);

      final flippedDate = initial.toggled(DocumentSortKey.createdAt);
      expect(flippedDate.direction, SortDirection.asc);

      final byName = flippedDate.toggled(DocumentSortKey.name);
      expect(byName.key, DocumentSortKey.name);
      expect(byName.direction, SortDirection.asc);

      final bySize = byName.toggled(DocumentSortKey.size);
      expect(bySize.key, DocumentSortKey.size);
      expect(bySize.direction, SortDirection.desc);
    });

    test('computeTypeCounts sorts by count descending then type ascending', () {
      final counts = computeTypeCounts([docA, docB, docC]);
      expect(counts.length, 2);
      expect(counts[0].type, 'pdf');
      expect(counts[0].count, 2);
      expect(counts[1].type, 'png');
      expect(counts[1].count, 1);
    });
  });

  group('validateUploadFiles', () {
    test('rejects empty selection, 0-byte files, and >50MB files', () {
      expect(validateUploadFiles([]), 'Keine Datei ausgewählt.');
      expect(
        validateUploadFiles([const UploadFileInput(name: 'empty.txt', size: 0)]),
        'empty.txt ist leer und wurde nicht hochgeladen.',
      );
      expect(
        validateUploadFiles([
          UploadFileInput(name: 'huge.pdf', size: AppConfig.maxUploadBytes + 1),
        ]),
        'huge.pdf ist größer als 50 MB und wurde nicht hochgeladen.',
      );
      expect(
        validateUploadFiles([const UploadFileInput(name: 'ok.pdf', size: 1024)]),
        isNull,
      );
    });
  });

  group('ApiException', () {
    test('parses ValidationProblemDetails and ProblemDetails', () {
      final req = RequestOptions(path: '/User/register');
      final validationErr = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 400,
          data: {
            'title': 'Validation Error',
            'errors': {
              'Email': ['A valid email address is required.'],
            },
          },
        ),
      );
      expect(
        ApiException.fromDio(validationErr).message,
        'A valid email address is required.',
      );

      final detailErr = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 409,
          data: {'title': 'Conflict', 'detail': 'Already exists'},
        ),
      );
      expect(ApiException.fromDio(detailErr).message, 'Already exists');

      final networkErr = DioException(requestOptions: req);
      expect(ApiException.fromDio(networkErr).isUnreachable, isTrue);
    });
  });
}
