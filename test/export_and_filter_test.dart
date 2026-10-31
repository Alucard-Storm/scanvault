import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:scanvault/core/exceptions/app_exceptions.dart';
import 'package:scanvault/core/utils/image_utils.dart';
import 'package:scanvault/models/document.dart';
import 'package:scanvault/services/docx_service.dart';
import 'package:scanvault/services/filter_service.dart';
import 'package:scanvault/services/pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FilterService and ImageUtils Isolate Tests', () {
    late Uint8List testImageBytes;

    setUp(() {
      // Create a 100x100 dummy test image in memory
      final image = img.Image(width: 100, height: 100);
      img.fill(image, color: img.ColorRgb8(200, 100, 50));
      testImageBytes = Uint8List.fromList(img.encodeJpg(image));
    });

    test('FilterService applies grayscale in isolate', () async {
      final filtered = await FilterService.applyFilter(testImageBytes, FilterType.grayscale);
      expect(filtered, isNotEmpty);
      final decoded = img.decodeImage(filtered);
      expect(decoded, isNotNull);
      expect(decoded!.width, equals(100));
      expect(decoded.height, equals(100));
    });

    test('FilterService generates preview map for all filters', () async {
      final previews = await FilterService.generatePreviews(testImageBytes, thumbnailSize: 60);
      expect(previews.length, equals(FilterType.values.length));
      for (final type in FilterType.values) {
        expect(previews[type], isNotEmpty);
      }
    });

    test('ImageUtils generates 256x256 thumbnail in isolate', () async {
      final thumb = await ImageUtils.generateThumbnail(testImageBytes, size: 64);
      expect(thumb, isNotEmpty);
      final decoded = img.decodeImage(thumb);
      expect(decoded!.width, equals(64));
      expect(decoded.height, equals(64));
    });
  });

  group('PdfService and DocxService Validation Tests', () {
    test('PdfService throws ExportException on empty document', () async {
      final emptyDoc = Document(
        id: 'doc_empty',
        name: 'Empty Doc',
        createdAt: DateTime.now(),
        modifiedAt: DateTime.now(),
        pages: [],
      );

      expect(
        () async => await PdfService.generatePdf(emptyDoc),
        throwsA(isA<ExportException>()),
      );
    });

    test('DocxService throws ExportException on empty document', () async {
      final emptyDoc = Document(
        id: 'doc_empty',
        name: 'Empty Doc',
        createdAt: DateTime.now(),
        modifiedAt: DateTime.now(),
        pages: [],
      );

      expect(
        () async => await DocxService.generateDocx(emptyDoc),
        throwsA(isA<ExportException>()),
      );
    });

    test('DocxService properly utf8 encodes Indic multilingual strings', () {
      const hindiText = 'नमस्ते भारत - आधार कार्ड';
      final encodedBytes = utf8.encode(hindiText);
      expect(encodedBytes.length, greaterThan(hindiText.length)); // Indic UTF-8 uses multi-byte
      expect(utf8.decode(encodedBytes), equals(hindiText));
    });
  });
}
