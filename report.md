# ScanVault: Comprehensive Codebase & Architecture Gap Analysis Report

**Project Name:** ScanVault  
**Repository Path:** `/home/alucard/Project/scanvault`  
**Generated Date:** 2026-10-28  
**Analysis Version:** 1.0.0  

---

## Table of Contents
1. [Executive Summary & Health Scorecard](#1-executive-summary--health-scorecard)
2. [Compilation, Static Analysis & Testing Gaps](#2-compilation-static-analysis--testing-gaps)
3. [Critical Showstopper Bugs & Runtime Faults](#3-critical-showstopper-bugs--runtime-faults)
   - [3.1 Locked Folder & Encryption System Breakdown](#31-locked-folder--encryption-system-breakdown)
   - [3.2 OcrService Singleton Disposal Crash](#32-ocrservice-singleton-disposal-crash)
   - [3.3 DOCX Unicode Character Corruption via codeUnits](#33-docx-unicode-character-corruption-via-codeunits)
   - [3.4 PDF Export Crash on Non-Latin / Indic Text](#34-pdf-export-crash-on-non-latin--indic-text)
   - [3.5 AdMob Native Ad Misconfiguration & Infinite Spinner](#35-admob-native-ad-misconfiguration--infinite-spinner)
4. [Data Persistence & Database Integrity Gaps](#4-data-persistence--database-integrity-gaps)
   - [4.1 Disabled SQLite Foreign Key Constraints](#41-disabled-sqlite-foreign-key-constraints)
   - [4.2 Lack of Database Transactions](#42-lack-of-database-transactions)
   - [4.3 N+1 Query Bottleneck in Document Fetching](#43-n1-query-bottleneck-in-document-fetching)
   - [4.4 Plaintext Database Storage of Confidential OCR Data](#44-plaintext-database-storage-of-confidential-ocr-data)
5. [State Management & Lifecycle Gaps](#5-state-management--lifecycle-gaps)
   - [5.1 Architectural Inconsistency: Static Classes vs Riverpod](#51-architectural-inconsistency-static-classes-vs-riverpod)
   - [5.2 Non-Persistent User Settings](#52-non-persistent-user-settings)
   - [5.3 Aggressive Loading State & UI Flickering](#53-aggressive-loading-state--ui-flickering)
   - [5.4 Out-of-Sync Providers on Background Mutations](#54-out-of-sync-providers-on-background-mutations)
6. [Feature Discrepancies: README Claims vs Code Reality](#6-feature-discrepancies-readme-claims-vs-code-reality)
   - [6.1 Multi-Language OCR Reality vs Marketing Claims](#61-multi-language-ocr-reality-vs-marketing-claims)
   - [6.2 Searchable PDF Overlay vs Appended Plaintext Page](#62-searchable-pdf-overlay-vs-appended-plaintext-page)
   - [6.3 Disconnect Between Page OCR and Document OCR](#63-disconnect-between-page-ocr-and-document-ocr)
   - [6.4 Missing Thumbnail Generation & High Memory Pressure](#64-missing-thumbnail-generation--high-memory-pressure)
   - [6.5 Missing Core Document Editing Features](#65-missing-core-document-editing-features)
   - [6.6 Custom Storage Directory Ignored by Camera Scans](#66-custom-storage-directory-ignored-by-camera-scans)
   - [6.7 Phantom Dependencies Listed in Documentation](#67-phantom-dependencies-listed-in-documentation)
7. [Performance & UI Thread Blocking](#7-performance--ui-thread-blocking)
   - [7.1 Main Isolate Image Processing](#71-main-isolate-image-processing)
   - [7.2 Aspect Ratio Distortion in DOCX Output](#72-aspect-ratio-distortion-in-docx-output)
8. [Platform & Cross-Platform Incompatibilities](#8-platform--cross-platform-incompatibilities)
   - [8.1 iOS Fatal Crash on Camera / Biometric Launch](#81-ios-fatal-crash-on-camera--biometric-launch)
   - [8.2 Desktop and Web Crashes on App Startup](#82-desktop-and-web-crashes-on-app-startup)
   - [8.3 Android Manifest Permission Gaps](#83-android-manifest-permission-gaps)
   - [8.4 Cache Directory Deletion Defect](#84-cache-directory-deletion-defect)
9. [Dead Code & Repository Hygiene](#9-dead-code--repository-hygiene)
10. [Prioritized Remediation Roadmap](#10-prioritized-remediation-roadmap)
11. [Feasibility Analysis: Adopting Indra OCR (`datalab-to/indra`) for Indian Languages](#11-feasibility-analysis-adopting-indra-ocr-datalab-toindra-for-indian-languages)
    - 👉 *Full Technical Blueprint:* [`ocr_model_implementation_guide.md`](file:///home/alucard/Project/scanvault/ocr_model_implementation_guide.md)

---

## 1. Executive Summary & Health Scorecard

ScanVault is positioned as a privacy-centric, mobile document scanner application developed with Flutter, Riverpod, Google ML Kit, SQLite, and AES encryption. It includes support for 10 Indian localizations (`.arb` files) and an extensive `repowiki/` documentation tree.

However, an exhaustive audit of the source code reveals severe architectural deficiencies, fatal runtime exceptions, broken security lifecycles, and substantial discrepancies between the advertised features in [README.md](file:///home/alucard/Project/scanvault/README.md) and the actual implementation in `lib/`.

### Health Scorecard

| Dimension | Grade | Status | Core Issue |
| :--- | :---: | :--- | :--- |
| **Testing & CI/CD** | **F** | Failing | The only test fails on boot (`ProviderScope` missing). 0% unit/widget test coverage. No CI pipelines. |
| **Security & Privacy** | **D** | Broken | Locked folder files cannot be viewed/exported; moving documents causes permanent data loss; SQLite DB is unencrypted. |
| **Stability & Runtime** | **D+** | High Risk | OCR service crashes permanently after first screen exit; PDF export crashes on Indian scripts; AdMob infinite spinner. |
| **Data Integrity** | **C-** | Vulnerable | SQLite foreign keys disabled; no transactions for multi-table mutations; N+1 query overhead. |
| **Feature Accuracy** | **D** | Misleading | OCR is Latin-only (not 10 languages); no searchable PDF overlay; no page deletion or reordering; custom storage ignored. |
| **Performance** | **C** | Sub-optimal | Pure-Dart image encoding runs on the main UI isolate; thumbnails load full 12-48MP raw images into RAM. |
| **Cross-Platform** | **F** | Incompatible | Missing iOS permissions in `Info.plist` (instant crash); unconditional Android platform checks crash desktop/web. |
| **Localization & UI** | **B-** | Acceptable | 10 `.arb` files are 100% complete, but numerous user-facing strings remain hardcoded in English. Theme mode is not persisted. |

---

## 2. Compilation, Static Analysis & Testing Gaps

### 2.1 The Test Suite Fails Out of the Box
Running `flutter test` fails immediately on the sole test in the repository:

* **File:** [test/widget_test.dart](file:///home/alucard/Project/scanvault/test/widget_test.dart#L6-L12)
* **Error:**
  ```text
  Bad state: No ProviderScope found
  The relevant error-causing widget was: ScanVaultApp
  ```
* **Root Cause:**
  [`ScanVaultApp`](file:///home/alucard/Project/scanvault/lib/app.dart#L23) inherits from `ConsumerWidget` and reads providers on build. [test/widget_test.dart](file:///home/alucard/Project/scanvault/test/widget_test.dart#L8) mounts `const ScanVaultApp()` directly without wrapping it in a `ProviderScope`. Furthermore, even if wrapped in a `ProviderScope`, [`storageServiceProvider`](file:///home/alucard/Project/scanvault/lib/services/storage_service.dart#L8-L10) throws an `UnimplementedError` unless explicitly overridden, and [`DatabaseService.db`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L110-L115) throws a `StateError` because `DatabaseService.initialize()` is never mocked or run.

### 2.2 Static Analysis Warnings (`flutter analyze`)
Running `flutter analyze` produces 4 issues (3 compiler warnings and 1 style lint):

1. **Lines 266, 268, 272 of [lib/services/database_service.dart](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L266-L272):**
   ```text
   warning • This 'onError' handler must return a value assignable to 'FileSystemEntity', but ends without returning a value. Try adding a return statement • lib/services/database_service.dart:266:60 • body_might_complete_normally_catch_error
   ```
   `File.delete()` returns `Future<FileSystemEntity>`. Chaining `.catchError((_) {})` lacks a return value matching `FileSystemEntity`.
2. **Line 55 of [lib/screens/document_viewer/share_options_dialog.dart](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart#L55):**
   ```text
   info • Statements in an if should be enclosed in a block. Try wrapping the statement in a block • curly_braces_in_flow_control_structures
   ```

### 2.3 Zero Effective Unit and Integration Test Coverage
* There are **zero** unit tests for [`DatabaseService`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart), [`EncryptionService`](file:///home/alucard/Project/scanvault/lib/services/encryption_service.dart), [`PdfService`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart), [`DocxService`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart), or [`FilterService`](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart).
* There are **zero** state notifier tests for [`DocumentsNotifier`](file:///home/alucard/Project/scanvault/lib/providers/document_provider.dart#L14), [`FoldersNotifier`](file:///home/alucard/Project/scanvault/lib/providers/document_provider.dart#L62), or [`TagsNotifier`](file:///home/alucard/Project/scanvault/lib/providers/document_provider.dart#L109).
* There are **zero** widget or integration tests validating scan capture, folder locking, or PDF generation flows.

---

## 3. Critical Showstopper Bugs & Runtime Faults

### 3.1 Locked Folder & Encryption System Breakdown

ScanVault advertises biometric folder protection with AES-256 encryption. However, the implementation has critical flaws that result in unviewable files, data corruption, and information leakage:

1. **Encrypted Documents Cannot Be Viewed or Exported**:
   * When a folder is locked in [lib/screens/folders/folders_screen.dart](file:///home/alucard/Project/scanvault/lib/screens/folders/folders_screen.dart#L604), [`EncryptionService.encryptFiles`](file:///home/alucard/Project/scanvault/lib/services/encryption_service.dart#L132) encrypts files on disk in-place. The file bytes now begin with magic header `ENC:` followed by the IV and ciphertext.
   * When the user opens [lib/screens/folders/folder_detail_screen.dart](file:///home/alucard/Project/scanvault/lib/screens/folders/folder_detail_screen.dart#L48-L92) and passes biometric authentication, tapping a document navigates to [lib/screens/document_viewer/document_viewer_screen.dart](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart).
   * In [document_viewer_screen.dart:362-365](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L362-L365), the viewer directly loads:
     ```dart
     final imageWidget = Image.file(
       File(imagePath),
       fit: BoxFit.contain,
     );
     ```
   * Because the file is encrypted, the Flutter engine throws an `ImageCodecException` (corrupted image format). The user **cannot view any scanned pages** inside a locked folder.
   * Attempting to export to PDF ([`PdfService.generatePdf`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L38-L39)) or DOCX ([`DocxService.generateDocx`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L52)) reads the raw encrypted bytes from disk, crashing the PDF generator or embedding corrupted binaries.
2. **Permanent Data Loss When Moving Documents**:
   * In [document_viewer_screen.dart:237-240](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L237-L240), moving a document out of a folder to root simply updates the model:
     ```dart
     await ref.read(documentsProvider.notifier).updateDocument(
       document.copyWith(folderId: null),
     );
     ```
   * It **never decrypts** the document's image files. Because `folderId` is now `null`, the app loses the reference to the folder's encryption key. The files remain encrypted on disk forever, rendering them permanently unrecoverable.
   * Conversely, moving a document from root into a locked folder sets `folderId: folder.id` but **never encrypts** the files, defeating the security guarantee.
3. **Thumbnail Information Leakage**:
   * In [camera_screen.dart:181-197](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L181-L197) and [folders_screen.dart:597-604](file:///home/alucard/Project/scanvault/lib/screens/folders/folders_screen.dart#L597-L604), encryption is only performed on `p.imagePath` and `p.processedImagePath`.
   * If a document has a separate `thumbnailPath`, it is **not encrypted**, leaving visual previews accessible to any file manager on the device. If `thumbnailPath` shares the path with `p.imagePath`, then attempting to display the thumbnail on [HomeScreen](file:///home/alucard/Project/scanvault/lib/screens/home/home_screen.dart) crashes Flutter's image loader.
4. **Orphaned Encryption Keys**:
   * When a folder is deleted, [`DatabaseService.deleteFolder`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L389) deletes the SQLite row, but never calls [`EncryptionService.deleteKeyForFolder(folderId)`](file:///home/alucard/Project/scanvault/lib/services/encryption_service.dart#L30-L32). The cryptographic key remains orphaned in `FlutterSecureStorage` indefinitely.

---

### 3.2 OcrService Singleton Disposal Crash

* **Files:** [lib/services/ocr_service.dart:7, 65-67](file:///home/alucard/Project/scanvault/lib/services/ocr_service.dart#L7) and [lib/screens/ocr/ocr_screen.dart:49](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L49)
* **Code Trace:**
  ```dart
  // In OcrService:
  class OcrService {
    static final TextRecognizer _textRecognizer = TextRecognizer();
    static void dispose() {
      _textRecognizer.close();
    }
  }

  // In OcrScreenState:
  @override
  void dispose() {
    _textController.dispose();
    OcrService.dispose(); // Closes the static recognizer!
    super.dispose();
  }
  ```
* **Impact:**
  `_textRecognizer` is a `static final` singleton. When a user opens the OCR screen and navigates back, `OcrScreen.dispose()` permanently closes `_textRecognizer`. The next time the user scans a document (which triggers smart naming OCR in [`CameraScreen`](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L97)) or re-opens [`OcrScreen`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L56), calling `_textRecognizer.processImage(...)` throws a fatal unhandled native exception on a closed recognizer. OCR becomes entirely non-functional until the application is killed and relaunched.

---

### 3.3 DOCX Unicode Character Corruption via `codeUnits`

* **File:** [lib/services/docx_service.dart:92, 100, 297, 308, 339](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L92)
* **Code:**
  ```dart
  archive.addFile(ArchiveFile(
    'word/document.xml',
    documentXml.length,
    Uint8List.fromList(documentXml.codeUnits), // <-- Unicode truncation bug!
  ));
  ```
* **Impact:**
  In Dart, `String.codeUnits` yields 16-bit UTF-16 code units. Passing a list of integers greater than 255 to `Uint8List.fromList(...)` truncates them to 8-bit integers (`value & 0xFF`).
  Because ScanVault advertises support for 10 Indian languages (Hindi, Marathi, Bengali, Tamil, Telugu, Gujarati, Kannada, Malayalam, Punjabi), every character in these scripts has a Unicode codepoint > 255 (e.g. Hindi Devanagari `0x0900` - `0x097F`).
  Exporting any scanned document with extracted text in any of these languages produces **corrupted, unreadable garbage characters** in the Word document. The code must use `utf8.encode(documentXml)` instead.
* **Additional Exception on Empty Pages:**
  In [docx_service.dart:80](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L80):
  ```dart
  if (i != exportedIndices.last) { ... }
  ```
  If `document.pages` is empty or all indices are excluded by `selectedPageIndices`, calling `exportedIndices.last` throws `StateError: Bad state: No element`.

---

### 3.4 PDF Export Crash on Non-Latin / Indic Text

* **File:** [lib/services/pdf_service.dart:60-75, 112-132](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L60-L75)
* **Code:**
  ```dart
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Text(
          document.ocrText!,
          style: const pw.TextStyle(fontSize: 12),
        ),
      ],
    ),
  );
  ```
* **Impact:**
  The `package:pdf` library defaults to standard Type 1 PostScript fonts (Helvetica / Times), which are restricted to Latin-1 (ISO-8859-1). When `document.ocrText` contains text from any of the 10 supported Indian languages, calling `pdf.save()` throws an unhandled exception:
  ```text
  Exception: Font Helvetica does not contain character ... (U+0915, etc.)
  ```
  Exporting to PDF with OCR text crashes immediately. A TrueType / OpenType Unicode font (e.g., Google Noto Sans Devanagari / Bengali / Tamil) must be loaded and assigned to `pw.ThemeData.withFont(...)`.
* **Zero Pages Exception:**
  If a document has no valid image files on disk and `includeOcrText` is false, `pdf.save()` attempts to save an empty PDF, throwing `EmptyDocumentException: Cannot save empty document`.

---

### 3.5 AdMob Native Ad Misconfiguration & Infinite Spinner

* **Files:** [lib/services/ad_service.dart:43-50](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L43-L50) and [lib/screens/settings/settings_screen.dart:162-189](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L162-L189)
* **Root Cause 1 (`factoryId` conflict):**
  In [`AdService.loadNativeAd`](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L41-L50):
  ```dart
  return NativeAd(
    adUnitId: nativeAdUnitId,
    factoryId: 'listTile', // Requires native platform registration!
    request: const AdRequest(),
    nativeTemplateStyle: NativeTemplateStyle(...), // Template conflict!
  );
  ```
  Specifying `factoryId: 'listTile'` instructs the Google Mobile Ads SDK to look for a custom native platform view factory registered in Android Kotlin. However, [`MainActivity.kt`](file:///home/alucard/Project/scanvault/android/app/src/main/kotlin/com/unaveragedevs/scanvault/MainActivity.kt#L5) is an empty `FlutterFragmentActivity` with zero factories registered. This causes the ad load to fail every time. Furthermore, `factoryId` cannot be used concurrently with `nativeTemplateStyle`.
* **Root Cause 2 (Infinite Loading Spinner):**
  In [`SettingsScreen`](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L170-L189):
  ```dart
  if (_nativeAdIsLoaded && _nativeAd != null)
    Container(child: AdWidget(ad: _nativeAd!))
  else
    Container(
      child: Center(
        child: Column(children: [
          CircularProgressIndicator(),
          Text('Loading Ad...'),
        ]),
      ),
    )
  ```
  When the ad fails to load (due to offline mode, ad blocker, or the `factoryId` error), `_nativeAdIsLoaded` remains `false`. The UI permanently renders an active `CircularProgressIndicator()` with "Loading Ad...", which violates Google Play Ad Policies regarding deceptive loading states and degrades user experience.

---

## 4. Data Persistence & Database Integrity Gaps

### 4.1 Disabled SQLite Foreign Key Constraints
* **File:** [lib/services/database_service.dart:24-30](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L24-L30)
* **Detail:**
  In SQLite, foreign key constraints are **disabled by default**. They must be explicitly enabled per database connection via:
  ```dart
  onConfigure: (db) async {
    await db.execute('PRAGMA foreign_keys = ON;');
  }
  ```
* **Impact:**
  ScanVault's schema specifies `ON DELETE CASCADE` for pages and tag junction rows, and `ON DELETE SET NULL` for `documents.folder_id`. Because `PRAGMA foreign_keys = ON;` is never executed, SQLite silently ignores all cascading rules:
  1. Deleting a document leaves orphaned page rows in the `pages` table and orphaned associations in `document_tags`.
  2. Deleting a folder in [`DatabaseService.deleteFolder`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L389) leaves `documents.folder_id` pointing to a deleted folder ID.
  3. Deleting a tag in [`DatabaseService.deleteTag`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L432) leaves orphaned rows in `document_tags`.

### 4.2 Lack of Database Transactions
* **File:** [lib/services/database_service.dart:123-146, 230-259](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L123-L146)
* **Detail:**
  [`insertDocument`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L123) and [`updateDocument`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L230) execute multiple sequential database writes without a transaction. In `updateDocument`:
  ```dart
  await db.delete('pages', where: 'document_id = ?', whereArgs: [document.id]);
  for (final page in document.pages) {
    await insertPage(document.id, page); // If this throws, existing pages are already gone!
  }
  ```
  If an exception or app kill occurs while re-inserting pages, the document's pages are permanently erased from the database. All multi-step operations must be wrapped in `await db.transaction((txn) async { ... })`.

### 4.3 N+1 Query Bottleneck in Document Fetching
* **File:** [lib/services/database_service.dart:149-165](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L149-L165)
* **Detail:**
  ```dart
  final docs = await db.query('documents', orderBy: 'modified_at DESC');
  for (final doc in docs) {
    final pages = await getPagesForDocument(doc['id'] as String);
    final tagIds = await getTagIdsForDocument(doc['id'] as String);
    ...
  }
  ```
  Fetching 100 documents issues **201 distinct SQL queries** to the SQLite engine. This should be consolidated into a single indexed query with `LEFT JOIN` or grouped queries.

### 4.4 Plaintext Database Storage of Confidential OCR Data
* While image files in locked folders are encrypted on disk, `scanvault.db` is stored unencrypted in the app's sandboxed directory. The `documents.ocrText` and `pages.ocrText` columns store full text extracts (medical records, contracts, invoices) in **plain unencrypted SQLite text**. Any rooted device, backup extraction, or local vulnerability exposes sensitive document content.

---

## 5. State Management & Lifecycle Gaps

### 5.1 Architectural Inconsistency: Static Classes vs Riverpod
ScanVault mixes two opposing design patterns:
1. `StorageService` is injected through Riverpod via [`storageServiceProvider`](file:///home/alucard/Project/scanvault/lib/services/storage_service.dart#L8-L10).
2. All other services (`DatabaseService`, `EncryptionService`, `AuthService`, `FilterService`, `PdfService`, `DocxService`, `OcrService`) are static utility classes or singletons accessed globally.

This architecture prevents dependency injection, prevents unit testing without touching the local filesystem and SQLite, and makes it impossible to mock hardware services (Camera, Biometrics, ML Kit) in widget tests.

### 5.2 Non-Persistent User Settings
* **Theme Mode & Dynamic Colors:**
  In [lib/providers/theme_provider.dart:9-28](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L9-L28), [`ThemeModeNotifier`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L9) and [`SystemColorNotifier`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L22) store settings in RAM only. They do not read or write to `SharedPreferences`. Every time the user closes and reopens the app, the theme reverts to `ThemeMode.system` and dynamic colors revert to `false`.
* **Locale Default:**
  In [lib/providers/locale_provider.dart:12](file:///home/alucard/Project/scanvault/lib/providers/locale_provider.dart#L12), the initial state is hardcoded to `const Locale('en')` rather than querying `PlatformDispatcher.instance.locale`, contrary to the README claim: *"Automatically uses device language"*.

### 5.3 Aggressive Loading State & UI Flickering
* In [lib/providers/document_provider.dart:21, 69, 116](file:///home/alucard/Project/scanvault/lib/providers/document_provider.dart#L21), every mutating operation (`addDocument`, `updateDocument`, `deleteDocument`, `addFolder`, `deleteFolder`, `addTag`, `deleteTag`) immediately executes:
  ```dart
  state = const AsyncValue.loading();
  ```
  Dispatching `AsyncValue.loading()` unmounts the current document list on [HomeScreen](file:///home/alucard/Project/scanvault/lib/screens/home/home_screen.dart#L214) or [FoldersScreen](file:///home/alucard/Project/scanvault/lib/screens/folders/folders_screen.dart#L32), replaces the entire screen with a centered `CircularProgressIndicator()`, and resets the user's scroll position upon reload. State should be updated optimistically or using `state = AsyncValue.data(updatedList)`.

### 5.4 Out-of-Sync Providers on Background Mutations
* In [camera_screen.dart:121](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L121), when smart naming automatically detects a new category, it executes:
  ```dart
  await DatabaseService.insertFolder(newFolder);
  ```
  It bypasses `ref.read(foldersProvider.notifier)`. As a result, the newly created folder is invisible in the Folders UI until the application process is restarted.
* In [folder_detail_screen.dart:222-234](file:///home/alucard/Project/scanvault/lib/screens/folders/folder_detail_screen.dart#L222-L234), deleting a folder has an unresolved developer comment:
  ```dart
  // TODO: Logic to move documents to root is handled in provider or manually here?
  // Actually, simpler to just delete folder and let files exist with dangling ID or null it.
  await ref.read(foldersProvider.notifier).deleteFolder(folderId);
  ```
  Because `documentsProvider` is not updated, documents in that folder still retain the deleted `folderId` in memory.

---

## 6. Feature Discrepancies: README Claims vs Code Reality

| Feature | README Claim | Actual Codebase Implementation | Discrepancy Severity |
| :--- | :--- | :--- | :---: |
| **Multi-Language OCR** | "Extract text in multiple languages: English, Hindi, Bengali, Telugu, Marathi, Tamil, Gujarati, Kannada, Malayalam, Punjabi" | [ocr_service.dart:7](file:///home/alucard/Project/scanvault/lib/services/ocr_service.dart#L7) initializes default `TextRecognizer()`, which supports **Latin script only**. ML Kit does not support Bengali, Telugu, Gujarati, Kannada, Malayalam, or Punjabi OCR scripts. Devanagari requires a separate unconfigured script recognizer. | **Critical** |
| **Searchable PDF Text Layer** | "PDF Export: Generate high-quality PDFs with optional OCR text layer" | [pdf_service.dart:55-75](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L55-L75) simply appends a plain text page at the very end of the PDF document. There is **no invisible selectable text layer** overlaid on top of page images. | **High** |
| **Automatic Thumbnails** | "Automatic thumbnail creation for quick preview" | [camera_screen.dart:160](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L160) sets `thumbnailPath = newPath` (the original uncompressed 12MP-48MP camera scan). No thumbnail resizing is performed. | **High** |
| **Image Editor** | "Image Editor: Edit scanned pages with filters and enhancements" | [editor_screen.dart](file:///home/alucard/Project/scanvault/lib/screens/editor/editor_screen.dart) only supports applying 5 preset color filters. There is **no cropping**, **no edge adjustment**, and **no rotation**. | **Medium** |
| **Custom Storage** | "Custom Storage: Select custom storage directory" | [settings_screen.dart:330](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L330) sets custom path in prefs, but [camera_screen.dart:133](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L133) hardcodes `getApplicationDocumentsDirectory() / 'ScanVault'`. Custom storage is **ignored**. | **High** |
| **Glass Navigation** | "Glass Navigation: Premium glassmorphism bottom navigation bar" | [scaffold_with_navbar.dart:30](file:///home/alucard/Project/scanvault/lib/widgets/scaffold_with_navbar.dart#L30) uses standard Flutter Material 3 `NavigationBar` with zero blur or glassmorphism effects. | **Low** |
| **Tech Stack Packages** | `syncfusion_flutter_pdf`, `syncfusion_flutter_officechart`, `docx_template`, `flutter_image_compress` listed in README | **None of these packages exist** in [pubspec.yaml](file:///home/alucard/Project/scanvault/pubspec.yaml). DOCX is hand-rolled with raw XML strings; PDF uses `package:pdf`. | **Medium** |

### 6.3 Disconnect Between Page OCR and Document OCR
* In [lib/screens/ocr/ocr_screen.dart:84-96](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L84-L96), saving extracted text updates `page.ocrText` on the individual page. It explicitly does not update `document.ocrText`.
* In [lib/screens/document_viewer/share_options_dialog.dart:91](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart#L91), the "Include OCR Text" toggle is disabled unless `widget.document.ocrText != null && widget.document.ocrText!.isNotEmpty`.
* In [lib/services/pdf_service.dart:55](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L55), PDF generation only checks `document.ocrText`.
* **Result:** Because `document.ocrText` is never populated when extracting text from pages, the user cannot enable OCR export in the share dialog, and `PdfService` will never export the extracted text.

### 6.4 Missing Core Document Editing Features
In [lib/screens/document_viewer/document_viewer_screen.dart](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart):
* **No Single-Page Deletion:** A user can only delete the *entire* multi-page document. If page 3 of a 10-page document is blurry or accidental, it cannot be deleted.
* **No Page Reordering:** Users cannot reorder pages after scanning.
* **Misleading Edit Icon:** The edit button uses `Icons.crop_rotate` with tooltip `editPage`, but navigating to [EditorScreen](file:///home/alucard/Project/scanvault/lib/screens/editor/editor_screen.dart) provides no crop or rotate functionality.

---

## 7. Performance & UI Thread Blocking

### 7.1 Main Isolate Image Processing
* **Files:** [lib/services/filter_service.dart:15, 26, 74, 89](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart#L15) and [lib/screens/editor/editor_screen.dart:56, 93](file:///home/alucard/Project/scanvault/lib/screens/editor/editor_screen.dart#L56)
* **Problem:**
  The `image` package in Dart performs pure-software CPU image decoding, matrix transformation, and JPEG compression.
  A standard modern smartphone capture (12MP: 4000x3000) produces a raw RGBA memory buffer of ~48 MB.
  In [`FilterService.generatePreviews`](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart#L70), the app decodes the full image and encodes 5 separate thumbnails synchronously on the **main UI thread**.
  In [`FilterService.applyFilter`](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart#L11), full-resolution image filtering and JPEG encoding run directly on the UI isolate.
* **Impact:**
  The UI freezes completely for 2 to 5 seconds upon entering the editor or selecting a filter. Animation frames drop to 0 fps, causing extreme stutter and triggering Android ANR ("Application Not Responding") dialogs on mid-range devices. All image decoding/filtering must be moved to `Isolate.run()`.

### 7.2 Aspect Ratio Distortion in DOCX Output
* **File:** [lib/services/docx_service.dart:183-184](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L183-L184)
* **Code:**
  ```dart
  const width = 5486400;  // ~6 inches
  const height = 4114800; // ~4.5 inches (fixed 4:3 landscape ratio)
  ```
* **Impact:**
  Every page image inserted into the DOCX archive is forced into a fixed horizontal landscape box regardless of the original image dimensions. Standard A4/Letter portrait document scans are severely squished vertically and stretched horizontally.

---

## 8. Platform & Cross-Platform Incompatibilities

### 8.1 iOS Fatal Crash on Camera / Biometric Launch
* **File:** [ios/Runner/Info.plist](file:///home/alucard/Project/scanvault/ios/Runner/Info.plist)
* **Problem:**
  Apple's App Store and iOS runtime require explicit privacy permission strings in `Info.plist`. The current `ios/Runner/Info.plist` is completely missing:
  * `NSCameraUsageDescription` (Required for document scanning)
  * `NSPhotoLibraryUsageDescription` (Required for gallery image picking)
  * `NSFaceIDUsageDescription` (Required for `local_auth` biometric unlock)
* **Impact:**
  Launching the camera or attempting to unlock a locked folder on any iOS device causes the operating system to **terminate the app immediately** with a `SIGABRT` crash.

### 8.2 Desktop and Web Crashes on App Startup
* **File:** [lib/services/ad_service.dart:26-34](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L26-L34)
* **Code:**
  ```dart
  String get nativeAdUnitId {
    if (Platform.isAndroid) { ... }
    else {
      throw UnsupportedError('Unsupported platform');
    }
  }
  ```
* **Impact:**
  In [lib/main.dart:22](file:///home/alucard/Project/scanvault/lib/main.dart#L22), `AdService().initialize()` runs unconditionally on app boot.
  On Web, referencing `Platform.isAndroid` throws an unhandled `Unsupported operation: Platform._operatingSystem`.
  On macOS, Linux, and Windows, it throws `UnsupportedError('Unsupported platform')`.
  The app crashes on boot on all platforms except Android and iOS. Platform checks must guard `AdService` initialization: `if (!kIsWeb && Platform.isAndroid)`.

### 8.3 Android Manifest Permission Gaps
* [README.md:227](file:///home/alucard/Project/scanvault/README.md#L227) claims `android.permission.USE_BIOMETRIC` is requested.
* [android/app/src/main/AndroidManifest.xml](file:///home/alucard/Project/scanvault/android/app/src/main/AndroidManifest.xml) does not declare `<uses-permission android:name="android.permission.USE_BIOMETRIC" />`.
* Target SDK is set to 36 with `minSdk = 29`. Android minSdk 29 drops support for Android 8 and 9 (Oreo/Pie), needlessly eliminating ~15% of active devices in target emerging markets where Indian language localization is most relevant.

### 8.4 Cache Directory Deletion Defect
* In [lib/screens/settings/settings_screen.dart:264](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L264), `_clearCache` calls:
  ```dart
  final tempDir = await getTemporaryDirectory();
  if (await tempDir.exists()) {
    await tempDir.delete(recursive: true);
  }
  ```
  Deleting the OS `cacheDir` directory itself breaks plugins, webviews, and Flutter platform views that assume the temporary directory exists. The method should delete the *contents* of `tempDir`, not the directory itself.

---

## 9. Dead Code & Repository Hygiene

The following components are declared in the codebase but are completely unused:

| Dead Code Component | Location | Description |
| :--- | :--- | :--- |
| **[`FileUtils`](file:///home/alucard/Project/scanvault/lib/core/utils/file_utils.dart)** | `lib/core/utils/file_utils.dart` | Utility class defining `getDocumentsDirectory`, `saveToAppStorage`, and `deleteFile`. Never imported or called in any other file. |
| **[`ImageUtils`](file:///home/alucard/Project/scanvault/lib/core/utils/image_utils.dart)** | `lib/core/utils/image_utils.dart` | High-quality image resizing, rotation, and thumbnail generation functions. Completely unreferenced; the app loads raw scans instead. |
| **[`CameraService`](file:///home/alucard/Project/scanvault/lib/services/camera_service.dart)** | `lib/services/camera_service.dart` | Complete custom camera service wrapping `camera: ^0.11.1`. Unused because `CameraScreen` directly launches Google ML Kit Document Scanner. |
| **[`AppStrings`](file:///home/alucard/Project/scanvault/lib/core/constants/strings.dart)** | `lib/core/constants/strings.dart` | Hardcoded English string constants. Completely bypassed in favor of ARB localization files. |
| **[`AppColors`](file:///home/alucard/Project/scanvault/lib/core/constants/colors.dart)** | `lib/core/constants/colors.dart` | Color constants completely superseded by `ColorSchemes`. Never imported. |
| **`image_cropper: ^8.0.2`** | `pubspec.yaml:25` | Dependency declared in `pubspec.yaml`, but never imported or used anywhere in `lib/`. |
| **Hardcoded UI Strings** | `lib/screens/home/home_screen.dart:240, 314, 383-393`<br>`lib/screens/folders/folder_detail_screen.dart:81`<br>`lib/screens/folders/folders_screen.dart:564, 581, 615` | Multiple user-facing UI labels are hardcoded in English instead of using `AppLocalizations` (`'No results found'`, `'Delete (N)'`, `'Single Page'`, `'Batch Scan'`, `'Authentication required'`, `'Folder locked and encrypted'`). |

---

## 10. Prioritized Remediation Roadmap

### Phase 1: Critical Stability & Immediate Fixes (Day 1)
1. **Fix Test Suite**: Wrap [`ScanVaultApp`](file:///home/alucard/Project/scanvault/test/widget_test.dart#L8) in a `ProviderScope` with mock overrides for `storageServiceProvider` and mock initializers so `flutter test` succeeds.
2. **Resolve Analyzer Warnings**: Replace `.catchError((_) {})` in [lib/services/database_service.dart:266](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L266) with standard `try/catch` blocks.
3. **Fix OcrService Singleton Disposal**: Remove `_textRecognizer.close()` from [`OcrScreen.dispose`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L49) or make `TextRecognizer` lifecycle instanced.
4. **Fix DOCX Character Corruption**: Replace `Uint8List.fromList(documentXml.codeUnits)` with `utf8.encode(documentXml)` in [`DocxService`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L92). Add bounds checks for empty pages.
5. **Fix AdMob Crash & Infinite Spinner**: Remove `factoryId: 'listTile'` from [`AdService.loadNativeAd`](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L43). In [`SettingsScreen`](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L162), hide the ad container when ad loading fails instead of showing a permanent spinner.

### Phase 2: Security & Encryption Architecture Overhaul (Week 1)
1. **In-Memory Streaming Decryption**: Update [`DocumentViewerScreen`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L362) to detect if a file has the `ENC:` header, decrypt the bytes in memory, and render via `Image.memory()` rather than requiring permanent decryption on disk.
2. **Safe Document Migration**: In [`DocumentViewerScreen._moveToFolder`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L207), if moving between locked and unlocked folders, decrypt or encrypt the files appropriately.
3. **Key Cleanup**: Ensure [`DatabaseService.deleteFolder`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L389) calls [`EncryptionService.deleteKeyForFolder(id)`](file:///home/alucard/Project/scanvault/lib/services/encryption_service.dart#L30).
4. **Secure Storage for OCR Text**: Encrypt sensitive OCR text stored in SQLite or encrypt the database file using SQLCipher / encrypted SQLite.

### Phase 3: Multilingual Support & Export Correction (Week 2)
1. **Unicode PDF Fonts**: Bundle or dynamically load Google Noto Sans TTF fonts (Latin + Devanagari + Tamil + Telugu + Bengali) into [`PdfService`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart) to prevent crashes on Indian scripts.
2. **OCR Script Configuration**: Introduce a script selector for ML Kit text recognition (e.g., `TextRecognizer(script: TextRecognitionScript.devanagari)`) and update documentation to accurately reflect supported language scripts.
3. **Bridge Page OCR to Document OCR**: In [`OcrScreen._saveText`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L73), aggregate page OCR text into `document.ocrText` so `ShareOptionsDialog` and `PdfService` can include it in exports.
4. **DOCX Aspect Ratio**: Read image aspect ratios before exporting in [`DocxService`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L183) and calculate dynamic EMU dimensions.

### Phase 4: Database & State Management Optimization (Week 3)
1. **Enable SQLite Foreign Keys**: Add `onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON;')` in [`DatabaseService.initialize`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L24).
2. **Wrap Multi-Table Writes in Transactions**: Wrap `insertDocument`, `updateDocument`, and `deleteDocument` in `db.transaction(...)`.
3. **Eliminate N+1 Queries**: Rewrite [`DatabaseService.getAllDocuments`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L149) using joined queries.
4. **Persist Settings**: Wire [`themeModeProvider`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L5) and [`systemColorProvider`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L18) to `SharedPreferences`. Default locale to `PlatformDispatcher.instance.locale`.
5. **Smooth State Transitions**: Remove `state = const AsyncValue.loading()` on mutations in [`DocumentsNotifier`](file:///home/alucard/Project/scanvault/lib/providers/document_provider.dart#L14).

### Phase 5: Performance, Missing Features & Hygiene (Week 4)
1. **Background Isolate Image Processing**: Offload [`FilterService.applyFilter`](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart#L11) and preview generation to `Isolate.run()`.
2. **Generate Real Thumbnails**: Use [`ImageUtils.generateThumbnail`](file:///home/alucard/Project/scanvault/lib/core/utils/image_utils.dart#L29) during scan capture to save miniature 256x256 thumbnails for list/grid rendering.
3. **Connect Custom Storage**: Wire [`StorageService`](file:///home/alucard/Project/scanvault/lib/services/storage_service.dart) into [`CameraScreen`](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L133) so user storage directory preferences are honored.
4. **Add Page Management**: Add "Delete Page" and page reordering (reorderable list) in [`DocumentViewerScreen`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart).
5. **Integrate or Remove Cropper**: Wire `image_cropper` into [`EditorScreen`](file:///home/alucard/Project/scanvault/lib/screens/editor/editor_screen.dart) or remove the unused dependency.
6. **Platform Hygiene**: Add missing privacy strings to `ios/Runner/Info.plist`. Delete unused files (`FileUtils`, `AppStrings`, `AppColors`). Localize remaining hardcoded strings. Update README to match reality.


---

## 11. Feasibility Analysis: Adopting Indra OCR (`datalab-to/indra`) for Indian Languages

> [!TIP]
> **Complete Technical Guide Available:**  
> For the complete mobile architecture, INT8 quantization steps, Android Kotlin native engine, iOS bridge, and Flutter Dart implementation, refer to:  
> 👉 **[`ocr_model_implementation_guide.md`](file:///home/alucard/Project/scanvault/ocr_model_implementation_guide.md)**.

### 11.1 Overview of Indra OCR
**[Indra OCR](https://github.com/datalab-to/indra)** (by Datalab) is an open-source, ultra-compact optical character recognition model (~1 million parameters) designed specifically for fast CPU inference. Instead of relying on heavy Python frameworks like PyTorch or Transformers, Indra executes natively on **ONNX Runtime**.

### 11.2 Language Coverage vs ScanVault Requirements
ScanVault advertises OCR support for **English + 10 Indian regional languages**. Indra provides specialized ONNX models partitioned by script:

| ScanVault Language | Script Family | Indra Model File | Supported in Indra? |
| :--- | :--- | :--- | :---: |
| **English** | Latin | `rec.onnx` (5.04 MB) | **Yes** |
| **Hindi (हिंदी)** | Devanagari | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Marathi (मराठी)** | Devanagari | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Bengali (বাংলা)** | Eastern Nagari | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Tamil (தமிழ்)** | Tamil | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Telugu (తెలుగు)** | Telugu | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Gujarati (ગુજરાતી)** | Gujarati | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Kannada (ಕನ್ನಡ)** | Kannada | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Malayalam (മലയാളം)** | Malayalam | `rec_world.onnx` (5.63 MB) | **Yes** |
| **Punjabi (ਪੰਜਾਬੀ)** | Gurmukhi | `rec_world.onnx` (5.63 MB) | **Yes** |

> [!NOTE]
> **Verdict on Language Match:** **100% Coverage.** All 10 Indian languages advertised in ScanVault are directly supported by Indra's `rec_world.onnx` model.

### 11.3 Model Size & Resource Constraints
Traditional OCR models (like TrOCR, Nougat, or GOT-OCR2) range from 500 MB to 3 GB, making on-device mobile execution impractical. In contrast, Indra is uniquely suited for mobile edge deployment:

* **Line Detection (`det.onnx`):** 390 KB
* **Orientation Classification (`orient.onnx`):** 372 KB
* **Indic Recognition (`rec_world.onnx`):** 5.63 MB
* **English / Latin Recognition (`rec.onnx`):** 5.04 MB
* **Language Model Token Table (`lm_world.npz`):** 11.6 MB
* **Total Indic Footprint:** **~18 MB** (Small enough to bundle directly in app assets or download on-demand).

### 11.4 Integration Approaches for Flutter & Android

#### Path A: Pure On-Device Mobile Execution (Recommended for Privacy)
Because ScanVault's core philosophy is offline local vault privacy, running Indra locally on the device is the ideal architectural fit:
1. **Runtime:** Use the official **ONNX Runtime Mobile** C/C++ library or the `onnxruntime` Dart FFI package.
2. **Inference Pipeline:**
   * Pass scanned image to `det.onnx` to obtain text line bounding boxes.
   * Crop and normalize line patches.
   * Pass bounding boxes to `rec_world.onnx` for CTC character recognition.
   * Decode output token IDs using vocabulary mapping from `meta.json`.
3. **Pros:** 100% offline, zero server infrastructure costs, strictly private (no user documents leave the phone).
4. **Implementation Effort:** Medium-High. Requires porting image pre-processing (bilateral filter/normalization) and post-processing (CTC greedy decoding) from Python OpenCV into Dart or C++ via Android NDK / iOS FFI.

#### Path B: Lightweight Self-Hosted Microservice
1. **Architecture:** Deploy `indra-ocr` as a Python FastAPI container on a lightweight cloud instance (1-2 vCPUs without GPU).
2. **Flutter Integration:** In [`OcrService`](file:///home/alucard/Project/scanvault/lib/services/ocr_service.dart), issue a `multipart/form-data` HTTP POST request with the scanned page.
3. **Pros:** Instant implementation in Flutter (under 50 lines of Dart code); includes automatic reading order, table layout, and Markdown formatting provided by `conv.convert()`.
4. **Trade-offs:** Requires internet connection and a hosting server; user documents leave the device.

### 11.5 Licensing & Legal Feasibility
* **Code:** Apache 2.0.
* **Weights (`datalab-to/indra-ocr`):** Modified OpenRAIL-M.
  * **Free** for personal, research, and commercial use for companies/projects with less than **$20 million** in funding or revenue.
  * Prohibition against hosting a public competing commercial OCR API service.
  * **Verdict:** Fully compliant for ScanVault as an end-user mobile document scanner application.
