import 'package:flutter_test/flutter_test.dart';
import 'package:scanvault/services/ocr_service.dart';
import 'package:scanvault/services/smart_naming_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SmartNamingService Indic & Multilingual Tests', () {
    test('detects Hindi/Indic invoice and formats date', () {
      final suggestion = SmartNamingService.analyzeContent('कर चालान कुल भुगतान 2026-10-31');
      expect(suggestion.name, equals('Invoice 2026-10-31'));
      expect(suggestion.category, equals('Financial'));
    });

    test('detects Indian ID Card (Aadhaar / पहचान पत्र)', () {
      final suggestion = SmartNamingService.analyzeContent('भारत सरकार आधार पहचान पत्र');
      expect(suggestion.name, equals('ID Card'));
      expect(suggestion.category, equals('Personal'));
    });

    test('detects Indian Receipt (पावती / రసీదు)', () {
      final suggestion = SmartNamingService.analyzeContent('पावती रसीद 2026-05-10');
      expect(suggestion.name, equals('Receipt 2026-05-10'));
      expect(suggestion.category, equals('Financial'));
    });

    test('detects Legal Contract (इकरारनामा / करार / ஒப்பந்தம்)', () {
      final suggestion = SmartNamingService.analyzeContent('भागीदारी इकरारनामा करार');
      expect(suggestion.name, equals('Contract'));
      expect(suggestion.category, equals('Legal'));
    });

    test('detects Medical Record across regional scripts', () {
      final suggestionTamil = SmartNamingService.analyzeContent('மருத்துவ அறிக்கை நோயாளி');
      expect(suggestionTamil.name, equals('Medical Record'));
      expect(suggestionTamil.category, equals('Medical'));

      final suggestionHindi = SmartNamingService.analyzeContent('प्रिस्क्रिप्शन चिकित्सा रिपोर्ट');
      expect(suggestionHindi.name, equals('Medical Record'));
      expect(suggestionHindi.category, equals('Medical'));
    });
  });

  group('OcrService Lifecycle Tests', () {
    test('dispose is idempotent and safe', () {
      expect(() => OcrService.dispose(), returnsNormally);
      expect(() => OcrService.dispose(), returnsNormally);
    });

    test('extractTextWithBlocks wraps recognized text', () async {
      final result = await OcrService.extractTextWithBlocks('non_existent.jpg');
      expect(result.blocks, isNotEmpty);
      expect(result.blocks.first.language, equals('multilingual'));
    });
  });
}
