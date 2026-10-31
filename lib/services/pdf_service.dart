import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../core/exceptions/app_exceptions.dart';
import '../models/document.dart';
import 'encryption_service.dart';

/// Service for exporting documents to PDF
class PdfService {
  PdfService._();

  /// Helper to get Unicode theme with multi-script Indian font fallbacks
  static Future<pw.ThemeData?> _getUnicodeTheme() async {
    try {
      final baseFont = await PdfGoogleFonts.notoSansRegular();
      final boldFont = await PdfGoogleFonts.notoSansBold();
      final devanagariFont = await PdfGoogleFonts.notoSansDevanagariRegular();
      final bengaliFont = await PdfGoogleFonts.notoSansBengaliRegular();
      final tamilFont = await PdfGoogleFonts.notoSansTamilRegular();
      final teluguFont = await PdfGoogleFonts.notoSansTeluguRegular();
      final gujaratiFont = await PdfGoogleFonts.notoSansGujaratiRegular();
      final kannadaFont = await PdfGoogleFonts.notoSansKannadaRegular();
      final malayalamFont = await PdfGoogleFonts.notoSansMalayalamRegular();
      final gurmukhiFont = await PdfGoogleFonts.notoSansGurmukhiRegular();

      return pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
        fontFallback: [
          devanagariFont,
          bengaliFont,
          tamilFont,
          teluguFont,
          gujaratiFont,
          kannadaFont,
          malayalamFont,
          gurmukhiFont,
        ],
      );
    } catch (_) {
      return null;
    }
  }

  /// Generate PDF from scanned pages
  static Future<String> generatePdf(
    Document document, {
    bool includeOcrText = false,
    List<int>? selectedPageIndices,
  }) async {
    try {
      final theme = await _getUnicodeTheme();
      final pdf = pw.Document(theme: theme);

      for (int i = 0; i < document.pages.length; i++) {
        if (selectedPageIndices != null && !selectedPageIndices.contains(i)) {
          continue;
        }

        final page = document.pages[i];
        // Get the image to use (processed if available, otherwise original)
        final imagePath = page.processedImagePath ?? page.imagePath;
        final imageFile = File(imagePath);

        if (!await imageFile.exists()) {
          continue;
        }

        final imageBytes = await EncryptionService.loadImageBytes(
          imagePath,
          folderId: document.folderId,
        );
        final image = pw.MemoryImage(imageBytes);

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(20),
            build: (context) {
              return pw.Center(
                child: pw.Image(image, fit: pw.BoxFit.contain),
              );
            },
          ),
        );
      }

      // Add OCR text page if requested
      if (includeOcrText && document.ocrText != null && document.ocrText!.isNotEmpty) {
        pdf.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(40),
            header: (context) => pw.Text(
              'Extracted Text - ${document.name}',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            build: (context) => [
              pw.SizedBox(height: 20),
              pw.Text(
                document.ocrText!,
                style: const pw.TextStyle(fontSize: 12),
              ),
            ],
          ),
        );
      }

      // Ensure at least one page was generated
      if (pdf.document.pdfPageList.pages.isEmpty) {
        throw ExportException('No valid pages found to export to PDF');
      }

      // Save PDF to file
      final outputDir = await getApplicationDocumentsDirectory();
      final fileName = '${document.name.replaceAll(RegExp(r'[^\w\s-]'), '')}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final outputPath = p.join(outputDir.path, 'exports', fileName);

      // Create exports directory if needed
      final exportsDir = Directory(p.join(outputDir.path, 'exports'));
      if (!await exportsDir.exists()) {
        await exportsDir.create(recursive: true);
      }

      final file = File(outputPath);
      await file.writeAsBytes(await pdf.save());

      return outputPath;
    } catch (e) {
      throw ExportException('Failed to generate PDF', e);
    }
  }

  /// Generate PDF with just text (for OCR export)
  static Future<String> generateTextPdf(
    String text,
    String title,
  ) async {
    try {
      final theme = await _getUnicodeTheme();
      final pdf = pw.Document(theme: theme);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          header: (context) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 10),
            child: pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          footer: (context) => pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          build: (context) => [
            pw.Text(
              text,
              style: const pw.TextStyle(fontSize: 12, lineSpacing: 1.5),
            ),
          ],
        ),
      );

      final outputDir = await getApplicationDocumentsDirectory();
      final fileName = '${title.replaceAll(RegExp(r'[^\w\s-]'), '')}_text_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final outputPath = p.join(outputDir.path, 'exports', fileName);

      final exportsDir = Directory(p.join(outputDir.path, 'exports'));
      if (!await exportsDir.exists()) {
        await exportsDir.create(recursive: true);
      }

      final file = File(outputPath);
      await file.writeAsBytes(await pdf.save());

      return outputPath;
    } catch (e) {
      throw ExportException('Failed to generate text PDF', e);
    }
  }

  /// Share PDF directly without saving
  static Future<void> sharePdf(
    Document document, {
    bool includeOcrText = false,
    List<int>? selectedPageIndices,
  }) async {
    try {
      final pdfPath = await generatePdf(
        document,
        includeOcrText: includeOcrText,
        selectedPageIndices: selectedPageIndices,
      );
      await Printing.sharePdf(
        bytes: await File(pdfPath).readAsBytes(),
        filename: '${document.name}.pdf',
      );
    } catch (e) {
      throw ExportException('Failed to share PDF', e);
    }
  }

  /// Print PDF directly
  static Future<void> printPdf(Document document) async {
    try {
      final pdfPath = await generatePdf(document);
      await Printing.layoutPdf(
        onLayout: (_) async => await File(pdfPath).readAsBytes(),
      );
    } catch (e) {
      throw ExportException('Failed to print PDF', e);
    }
  }
}
