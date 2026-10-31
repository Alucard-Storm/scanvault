import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/exceptions/app_exceptions.dart';
import 'encryption_service.dart';

/// Service for on-device multilingual OCR text extraction using Indra ONNX Runtime
class OcrService {
  static const MethodChannel _channel =
      MethodChannel('com.unaveragedevs.scanvault/indra_ocr');

  static Future<void>? _initFuture;
  static bool _initialized = false;

  /// Ensure models are extracted from assets and ONNX engine is initialized
  static Future<void> initialize() async {
    if (_initialized) return;
    _initFuture ??= _doInitialize();
    await _initFuture;
  }

  static Future<void> _doInitialize() async {
    try {
      final supportDir = await getApplicationSupportDirectory();
      final modelDir = Directory(p.join(supportDir.path, 'ocr_models'));
      if (!await modelDir.exists()) {
        await modelDir.create(recursive: true);
      }

      final detFile = File(p.join(modelDir.path, 'det_int8.onnx'));
      final recFile = File(p.join(modelDir.path, 'rec_world_int8.onnx'));
      final metaFile = File(p.join(modelDir.path, 'meta.json'));

      // Extract quantized detection model if missing or empty
      if (!await detFile.exists() || await detFile.length() == 0) {
        final data = await rootBundle.load('assets/models/det_int8.onnx');
        await detFile.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }

      // Extract quantized multilingual recognition model if missing or empty
      if (!await recFile.exists() || await recFile.length() == 0) {
        final data = await rootBundle.load('assets/models/rec_world_int8.onnx');
        await recFile.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }

      // Extract vocabulary metadata if missing or empty
      if (!await metaFile.exists() || await metaFile.length() == 0) {
        final data = await rootBundle.load('assets/models/meta.json');
        await metaFile.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }

      await _channel.invokeMethod('initialize', {
        'detPath': detFile.path,
        'recPath': recFile.path,
        'metaPath': metaFile.path,
      });

      _initialized = true;
    } on MissingPluginException {
      // In tests or unsupported environments, mark as initialized without native crash
      _initialized = true;
    } catch (e) {
      _initFuture = null;
      throw OcrException('Failed to initialize Indra OCR engine', e);
    }
  }

  /// Extract text from an image file (supports both plaintext and encrypted vault images)
  static Future<String> extractText(String imagePath, {String? folderId}) async {
    File? tempDecryptedFile;
    try {
      await initialize();

      String targetPath = imagePath.replaceFirst('file://', '');

      // Handle encrypted vault file if applicable
      final file = File(targetPath);
      if (await file.exists() && await EncryptionService.isFileEncrypted(targetPath)) {
        final bytes = await EncryptionService.loadImageBytes(targetPath, folderId: folderId);
        final tempDir = await getTemporaryDirectory();
        tempDecryptedFile = File(p.join(
          tempDir.path,
          'ocr_${DateTime.now().millisecondsSinceEpoch}_${p.basename(targetPath)}.jpg',
        ));
        await tempDecryptedFile.writeAsBytes(bytes, flush: true);
        targetPath = tempDecryptedFile.path;
      }

      final String? result = await _channel.invokeMethod<String>('extractText', {
        'imagePath': targetPath,
      });

      return result?.trim() ?? '';
    } on MissingPluginException {
      return '';
    } catch (e) {
      throw OcrException('Failed to extract text from image', e);
    } finally {
      // Ensure zero unencrypted bytes linger on storage
      if (tempDecryptedFile != null && await tempDecryptedFile.exists()) {
        try {
          await tempDecryptedFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Extract text with block information for structured output
  static Future<OcrResult> extractTextWithBlocks(
    String imagePath, {
    String? folderId,
  }) async {
    try {
      final text = await extractText(imagePath, folderId: folderId);
      final lines = text
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      final blocks = [
        TextBlockResult(
          text: text,
          lines: lines,
          language: 'multilingual',
        )
      ];

      return OcrResult(
        fullText: text,
        blocks: blocks,
      );
    } catch (e) {
      throw OcrException('Failed to extract text blocks from image', e);
    }
  }

  /// Extract text from multiple images and combine
  static Future<String> extractTextFromMultipleImages(
    List<String> imagePaths, {
    String? folderId,
  }) async {
    final texts = <String>[];
    for (int i = 0; i < imagePaths.length; i++) {
      final text = await extractText(imagePaths[i], folderId: folderId);
      if (text.isNotEmpty) {
        texts.add('--- Page ${i + 1} ---\n$text');
      }
    }
    return texts.join('\n\n');
  }

  /// No-op dispose: preserves initialized ONNX runtime sessions across screen transitions
  static void dispose() {
    // Retained as a safe no-op for backward compatibility so future scans never crash.
  }
}

/// Result of OCR processing
class OcrResult {
  final String fullText;
  final List<TextBlockResult> blocks;

  OcrResult({
    required this.fullText,
    required this.blocks,
  });
}

/// A single text block result
class TextBlockResult {
  final String text;
  final List<String> lines;
  final String language;

  TextBlockResult({
    required this.text,
    required this.lines,
    required this.language,
  });
}
