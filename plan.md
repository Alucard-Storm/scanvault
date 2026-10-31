# ScanVault Master Implementation & Execution Plan (`plan.md`)

**Document Version:** 1.0.0  
**Project:** ScanVault (Privacy-Centric Multilingual Mobile Scanner)  
**Root Path:** `/home/alucard/Project/scanvault`  
**Reference Documents:**
* Codebase Audit & Gap Analysis: [`report.md`](file:///home/alucard/Project/scanvault/report.md)
* On-Device OCR Architecture: [`ocr_model_implementation_guide.md`](file:///home/alucard/Project/scanvault/ocr_model_implementation_guide.md)
* Product Innovation & Differentiation Blueprint: [`suggestions.md`](file:///home/alucard/Project/scanvault/suggestions.md)

---

## 1. Executive Summary & Progress Dashboard

This implementation plan unifies the critical stability fixes from [`report.md`](file:///home/alucard/Project/scanvault/report.md), the on-device multilingual OCR architecture from [`ocr_model_implementation_guide.md`](file:///home/alucard/Project/scanvault/ocr_model_implementation_guide.md), and the privacy/market differentiation features from [`suggestions.md`](file:///home/alucard/Project/scanvault/suggestions.md). 

It is designed as an actionable, trackable master checklist for engineering execution.

### High-Level Progress Tracker

```mermaid
pie title Implementation Progress by Phase
    "Phase 0: Triage & Stability (Done)" : 6
    "Phase 1: Vault Security & DB Integrity (Done)" : 6
    "Phase 2: Indra Multilingual OCR (Not Started)" : 8
    "Phase 3: Core Pipeline & Export Fixes (Not Started)" : 7
    "Phase 4: Privacy & Regional Differentiation (Not Started)" : 6
    "Phase 5: Business Intelligence & AirVault (Not Started)" : 6
    "Phase 6: Edge AI & QoL Polish (Not Started)" : 7
```

| Phase | Milestone | Priority | Tasks | Status |
| :--- | :--- | :---: | :---: | :---: |
| **Phase 0** | Triage, Test Suite, Analyzer & Platform Guards | **P0 (Immediate)** | 6 | `[DONE]` |
| **Phase 1** | Vault Security, In-Memory Decryption & DB Integrity | **P0 (Critical)** | 6 | `[DONE]` |
| **Phase 2** | Indra ONNX Multilingual OCR Integration (10 Languages) | **P1 (Core)** | 8 | `[NOT STARTED]` |
| **Phase 3** | Core Scanner Pipeline, Thumbnail & Export Remediation | **P1 (Core)** | 7 | `[NOT STARTED]` |
| **Phase 4** | Zero-Knowledge Privacy & Regional Differentiation | **P1 (High)** | 6 | `[NOT STARTED]` |
| **Phase 5** | Indian Business Intelligence & AirVault P2P Transfer | **P2 (Strategic)** | 6 | `[NOT STARTED]` |
| **Phase 6** | On-Device Edge AI, QoL Delight & System Polish | **P3 (Advanced)** | 7 | `[NOT STARTED]` |

---

## 2. Master Traceability Matrix

| Area | Current Gap / Defect in Codebase | Proposed Feature / Target Architectural State | Reference Sources |
| :--- | :--- | :--- | :--- |
| **Testing** | `widget_test.dart` crashes on `ProviderScope` | Mocked test harness passing `flutter test` | [`report.md#2.1`](file:///home/alucard/Project/scanvault/report.md#L75) |
| **Security** | Encrypted files crash viewer/exports; moving docs loses keys | In-memory streaming decryption via [`EncryptionService`](file:///home/alucard/Project/scanvault/lib/services/encryption_service.dart) & safe migration | [`report.md#3.1`](file:///home/alucard/Project/scanvault/report.md#L109), [`suggestions.md#2.1`](file:///home/alucard/Project/scanvault/suggestions.md#L72) |
| **Database** | Foreign keys disabled, no transactions, N+1 query overhead | `PRAGMA foreign_keys = ON;`, `db.transaction`, joined queries | [`report.md#4.1-4.3`](file:///home/alucard/Project/scanvault/report.md#L255) |
| **OCR Engine** | ML Kit Latin-only; singleton closed on screen disposal | Native **Indra OCR** on ONNX Runtime Mobile for English + 10 Indian languages | [`ocr_model_implementation_guide.md#2-6`](file:///home/alucard/Project/scanvault/ocr_model_implementation_guide.md#L54), [`report.md#3.2`](file:///home/alucard/Project/scanvault/report.md#L142) |
| **PDF Export** | Crashes on Indic text; no true searchable text overlay | Noto Sans Unicode font embedding; Bilingual "Sandwich" searchable PDF layer | [`report.md#3.4`](file:///home/alucard/Project/scanvault/report.md#L192), [`suggestions.md#5.1`](file:///home/alucard/Project/scanvault/suggestions.md#L179) |
| **DOCX Export** | UTF-16 truncation via `codeUnits`; distorted 4:3 ratio | UTF-8 encoding; dynamic EMU aspect ratio calculation | [`report.md#3.3`](file:///home/alucard/Project/scanvault/report.md#L168), [`report.md#7.2`](file:///home/alucard/Project/scanvault/report.md#L376) |
| **Performance** | Main thread image filtering freezes UI; unscaled thumbnails | `Isolate.run()` image processing; 256px thumbnail generation | [`report.md#7.1`](file:///home/alucard/Project/scanvault/report.md#L366), [`report.md#6.4`](file:///home/alucard/Project/scanvault/report.md#L344) |
| **Platform** | Missing iOS permissions in `Info.plist`; AdMob crash | Complete iOS usage descriptions; sanitized AdMob template configuration | [`report.md#8.1`](file:///home/alucard/Project/scanvault/report.md#L390), [`report.md#3.5`](file:///home/alucard/Project/scanvault/report.md#L220) |
| **Privacy Differentiator**| Unmasked sharing of Aadhaar/PAN identity cards | 1-Tap Smart PII Auto-Redaction with Verhoeff/Luhn checksums | [`suggestions.md#2.1`](file:///home/alucard/Project/scanvault/suggestions.md#L72) |
| **Cross-Device** | Cloud dependency or email to move PDFs to PC | "AirVault" offline local P2P Wi-Fi HTTP transfer (`shelf` + QR) | [`suggestions.md#7.1`](file:///home/alucard/Project/scanvault/suggestions.md#L214) |
| **Business UX** | Passive image storage of UPI slips and GST bills | Structured field parsing for UPI receipts & GSTIN verification | [`suggestions.md#3.1-3.2`](file:///home/alucard/Project/scanvault/suggestions.md#L110) |

---

## 3. Phased Implementation Roadmap

---

### Phase 0: Triage, Compilation, Testing & Platform Guards (Day 1)
**Goal:** Fix failing unit tests, eliminate compiler and analyzer warnings, protect unsupported platforms from startup crashes, and establish baseline hygiene.

- [x] **Task 0.1: Repair Test Suite Harness (`widget_test.dart`)**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:** [`test/widget_test.dart`](file:///home/alucard/Project/scanvault/test/widget_test.dart)
  - **Action Items:**
    1. Wrap [`ScanVaultApp`](file:///home/alucard/Project/scanvault/lib/app.dart) in a [`ProviderScope`](file:///home/alucard/Project/scanvault/test/widget_test.dart#L8) within `testWidgets`.
    2. Provide mock overrides for [`storageServiceProvider`](file:///home/alucard/Project/scanvault/lib/services/storage_service.dart#L8-L10).
    3. Initialize mock values for `SharedPreferences` and Flutter bindings.
  - **Verification:** Run `flutter test` and confirm 100% pass with 0 failures.

- [x] **Task 0.2: Resolve Static Analyzer Warnings (`flutter analyze`)**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:**
    - [`lib/services/database_service.dart:266-272`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L266-L272)
    - [`lib/screens/document_viewer/share_options_dialog.dart:55`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart#L55)
  - **Action Items:**
    1. Replace invalid `.catchError((_) {})` chains on `File.delete()` with standard `try/catch` blocks returning `null`.
    2. Enclose conditional statement in [`share_options_dialog.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart#L55) with curly braces `{}`.
  - **Verification:** Run `flutter analyze` and confirm `0 issues found!`.

- [x] **Task 0.3: Fix iOS Permission Crash Hazards (`Info.plist`)**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:** [`ios/Runner/Info.plist`](file:///home/alucard/Project/scanvault/ios/Runner/Info.plist)
  - **Action Items:**
    1. Add `NSCameraUsageDescription` ("ScanVault requires camera access to scan documents").
    2. Add `NSPhotoLibraryUsageDescription` ("ScanVault requires photo library access to import images").
    3. Add `NSFaceIDUsageDescription` ("ScanVault requires Face ID / Touch ID to unlock protected folders").
  - **Verification:** Inspect `Info.plist` XML structure; verify iOS builds and launches without `SIGABRT`.

- [x] **Task 0.4: Guard Startup Services Against Web & Desktop Crashes**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:**
    - [`lib/services/ad_service.dart:26-34`](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L26-L34)
    - [`lib/main.dart:22`](file:///home/alucard/Project/scanvault/lib/main.dart#L22)
  - **Action Items:**
    1. Wrap [`AdService().initialize()`](file:///home/alucard/Project/scanvault/lib/main.dart#L22) with `if (!kIsWeb && (Platform.isAndroid || Platform.isIOS))`.
    2. Ensure `nativeAdUnitId` returns empty string instead of throwing `UnsupportedError` on desktop/web targets.
  - **Verification:** App successfully launches in Linux/macOS/Web debugging modes without throwing unhandled platform errors.

- [x] **Task 0.5: Fix Android Manifest Permissions & SDK Config**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:** [`android/app/src/main/AndroidManifest.xml`](file:///home/alucard/Project/scanvault/android/app/src/main/AndroidManifest.xml)
  - **Action Items:**
    1. Declare `<uses-permission android:name="android.permission.USE_BIOMETRIC" />`.
    2. Retain camera and vibration permissions.
  - **Verification:** Check Android manifest merging in build logs.

- [x] **Task 0.6: Sanitize Temporary Cache Deletion Defect**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:** [`lib/screens/settings/settings_screen.dart:264`](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L264)
  - **Action Items:**
    1. Modify `_clearCache` to iterate over children of `getTemporaryDirectory()` and delete entities individually instead of deleting `tempDir` itself.
  - **Verification:** Clearing cache removes internal junk files without breaking downstream plugin temporary file creation.

---

### Phase 1: Security & Storage Lifecycle Repair (Week 1)
**Goal:** Fix the broken locked folder encryption lifecycle so locked files can be viewed and exported, prevent permanent data loss during document moves, and secure the SQLite database.

```mermaid
flowchart TD
    Disk["Encrypted File on Disk (ENC: + IV + Ciphertext)"] --> Read["Read Raw Bytes into Memory Buffer"]
    Read --> Check{"Has 'ENC:' Header?"}
    Check -- Yes --> Decrypt["Decrypt via AES-GCM/CBC with Folder Key"]
    Check -- No --> Passthrough["Use Raw Image Bytes"]
    Decrypt --> Render["Render via Image.memory() in UI"]
    Decrypt --> PDF["Pass Decrypted Stream to PdfService / DocxService"]
    style Decrypt fill:#c8e6c9,stroke:#2e7d32
```

- [x] **Task 1.1: In-Memory Streaming Decryption for Document Viewer**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/screens/document_viewer/document_viewer_screen.dart:362-365`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L362-L365)
    - [`lib/services/encryption_service.dart`](file:///home/alucard/Project/scanvault/lib/services/encryption_service.dart)
    - [`lib/widgets/decrypted_image.dart`](file:///home/alucard/Project/scanvault/lib/widgets/decrypted_image.dart)
  - **Action Items:**
    1. Implement `EncryptionService.loadImageBytes(String path, {String? folderId})`: checks for `ENC:` header; if present, retrieves key from `FlutterSecureStorage`, decrypts in-memory, and returns `Uint8List`.
    2. Replace `Image.file(File(imagePath))` in [`DocumentViewerScreen`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L362) with `DecryptedImage(imagePath: imagePath, folderId: document.folderId)`.
    3. Ensure decrypted bytes never touch permanent storage unencrypted.
  - **Verification:** Place an image in a locked folder; verify it renders smoothly in the document viewer without throwing `ImageCodecException`.

- [x] **Task 1.2: Decryption Bridge for PDF & DOCX Export Pipelines**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/services/pdf_service.dart:38-39`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L38-L39)
    - [`lib/services/docx_service.dart:52`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L52)
  - **Action Items:**
    1. Update [`PdfService.generatePdf`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L38) to use `EncryptionService.loadImageBytes` for every page image.
    2. Update [`DocxService.generateDocx`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L52) to read decrypted image buffers before embedding in docx archives.
  - **Verification:** Export an encrypted document to PDF and DOCX; confirm generated files open correctly in external viewers with images intact.

- [x] **Task 1.3: Safe Document Migration Between Folders (Move / Unfolder)**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Medium
  - **Affected Files:** [`lib/screens/document_viewer/document_viewer_screen.dart:207-240`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart#L207-L240)
  - **Action Items:**
    1. When moving a document out of a locked folder to root: decrypt files on disk using the source folder key before setting `folderId = null`.
    2. When moving a document from root into a locked folder: encrypt files on disk using destination folder key before setting `folderId = targetFolder.id`.
    3. When moving between two locked folders: decrypt with source key, re-encrypt with destination key.
  - **Verification:** Move document between locked folder and root; confirm document remains viewable at every step with no orphaned ciphertext.

- [x] **Task 1.4: Cryptographic Key Lifecycle & Folder Deletion Cleanup**
  - **Status:** `[DONE]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:** [`lib/services/database_service.dart:389`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L389)
  - **Action Items:**
    1. In [`DatabaseService.deleteFolder`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L389), call `await EncryptionService.deleteKeyForFolder(folderId)`.
    2. Delete any decrypted/encrypted child images safely or move them to root decrypted before key removal.
  - **Verification:** Delete locked folder; verify key is purged from `FlutterSecureStorage` with no orphaned entries.

- [x] **Task 1.5: Enforce SQLite Foreign Keys & Cascade Constraints**
  - **Status:** `[DONE]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:** [`lib/services/database_service.dart:24-30`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L24-L30)
  - **Action Items:**
    1. In `openDatabase`, add callback:
       ```dart
       onConfigure: (db) async {
         await db.execute('PRAGMA foreign_keys = ON;');
       },
       ```
    2. Verify `ON DELETE CASCADE` triggers for `pages` and `document_tags`.
  - **Verification:** Delete a document row in SQLite; verify its pages and tag links are automatically pruned.

- [x] **Task 1.6: Atomic Multi-Table Mutations (Transactions) & N+1 Query Fix**
  - **Status:** `[DONE]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:** [`lib/services/database_service.dart:123-165, 230-259`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L123-L165)
  - **Action Items:**
    1. Wrap [`insertDocument`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L123) and [`updateDocument`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L230) in `await db.transaction((txn) async { ... })`.
    2. Refactor [`getAllDocuments`](file:///home/alucard/Project/scanvault/lib/services/database_service.dart#L149) to fetch pages and tag IDs using single batch queries or `LEFT JOIN` queries instead of 201 sequential queries for 100 documents.
  - **Verification:** Measure SQLite retrieval latency for 100 documents; verify execution time drops by >80%.

---

### Phase 2: On-Device Multilingual OCR Migration (Indra OCR via ONNX Runtime Mobile) (Week 1 - Week 2)
**Goal:** Replace the Latin-only Google ML Kit text recognizer with **Indra OCR** running 100% on-device via Microsoft ONNX Runtime Mobile, providing full support for English and all 10 advertised Indian regional languages.

```mermaid
sequenceDiagram
    autonumber
    participant UI as Flutter Dart (OcrService)
    participant Channel as MethodChannel Bridge
    participant Engine as Android IndraOcrEngine (Kotlin)
    participant ORT as ONNX Runtime Mobile (NNAPI / CPU)

    UI->>Channel: extractText(imagePath)
    Channel->>Engine: recognizeImage(imagePath)
    Engine->>Engine: Downscale to max 1600px (divisible by 32)
    Engine->>ORT: det.onnx(normalizedTensor) -> Heatmap
    ORT-->>Engine: DBNet Probability Map
    Engine->>Engine: Extract line bounding boxes & crop
    loop For each detected line box
        Engine->>ORT: rec_world.onnx(lineCrop [1, 3, 48, W])
        ORT-->>Engine: CTC Logits [1, T, 4200]
        Engine->>Engine: ctcGreedyDecode(meta.json)
    end
    Engine->>Engine: Sort lines top-to-bottom reading order
    Engine-->>Channel: Complete recognized text
    Channel-->>UI: Return result
```

- [ ] **Task 2.1: Model Weights Retrieval & INT8 Edge Quantization**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:** `assets/models/`, `quantize.py`
  - **Action Items:**
    1. Clone raw model weights from Hugging Face `datalab-to/indra-ocr`:
       - `det.onnx` (390 KB), `orient.onnx` (372 KB), `rec_world.onnx` (5.63 MB), `rec.onnx` (5.04 MB), `meta.json` (212 KB).
    2. Execute dynamic INT8 quantization via Python:
       - Produces `det_int8.onnx` (~280 KB) and `rec_world_int8.onnx` (~2.9 MB).
    3. Place quantized models and `meta.json` in `assets/models/`.
    4. Register models in [`pubspec.yaml`](file:///home/alucard/Project/scanvault/pubspec.yaml#L110).
  - **Verification:** Verify total asset footprint is < 7 MB on disk.

- [ ] **Task 2.2: Android Gradle Dependency & Build Setup**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:** [`android/app/build.gradle.kts`](file:///home/alucard/Project/scanvault/android/app/build.gradle.kts)
  - **Action Items:**
    1. Add `implementation("com.microsoft.onnxruntime:onnxruntime-android:1.19.2")`.
    2. Add `implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")`.
  - **Verification:** Sync Gradle and verify project compiles cleanly without dependency resolution errors.

- [ ] **Task 2.3: Native Android Inference Engine (`IndraOcrEngine.kt`)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** High
  - **Affected Files:** `android/app/src/main/kotlin/com/unaveragedevs/scanvault/IndraOcrEngine.kt`
  - **Action Items:**
    1. Implement session initialization with Android NNAPI hardware acceleration fallback to 4 CPU threads.
    2. Implement image downscaling: cap detection input to max 1600px, ensure dimensions are multiples of 32.
    3. Implement CHW ImageNet normalization (`mean=[0.485, 0.456, 0.406]`, `std=[0.229, 0.224, 0.225]`).
    4. Implement line segmentation from probability map (threshold 0.3, horizontal projection or contour bounding box extraction).
    5. Implement line crop normalization: fixed height of 48px, preserving aspect ratio.
    6. Implement `rec_world.onnx` line inference.
    7. Implement CTC greedy decoding with blank suppression and character token lookup using `meta.json`.
    8. Implement reading order sorting (Y-coordinate primary, X-coordinate secondary).
    9. Ensure all `OnnxTensor` instances are closed explicitly to prevent JNI memory leaks.
  - **Verification:** Unit test native engine with test bitmap; verify valid Hindi and English text extraction.

- [ ] **Task 2.4: Native Android Platform Channel Bridge (`MainActivity.kt`)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:** [`android/app/src/main/kotlin/com/unaveragedevs/scanvault/MainActivity.kt`](file:///home/alucard/Project/scanvault/android/app/src/main/kotlin/com/unaveragedevs/scanvault/MainActivity.kt)
  - **Action Items:**
    1. Set up `MethodChannel("com.unaveragedevs.scanvault/indra_ocr")`.
    2. Expose `initialize(detPath, recPath, metaPath)` on `Dispatchers.IO`.
    3. Expose `extractText(imagePath)` on `Dispatchers.Default` (background worker pool).
  - **Verification:** Flutter invokes `extractText` without freezing UI frames.

- [ ] **Task 2.5: Native iOS Integration (`Podfile` & `AppDelegate.swift`)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:**
    - `ios/Podfile`
    - `ios/Runner/AppDelegate.swift`
  - **Action Items:**
    1. Add `pod 'onnxruntime-mobile-c', '~> 1.19.2'` to `ios/Podfile`.
    2. In `AppDelegate.swift`, register `MethodChannel("com.unaveragedevs.scanvault/indra_ocr")`.
    3. Implement iOS inference pipeline using CoreML execution provider (`OrtSessionOptions.appendExecutionProvider_CoreML()`).
  - **Verification:** Test on iOS simulator/device; verify channel responses.

- [ ] **Task 2.6: Refactor Flutter `OcrService.dart` & Eliminate Singleton Crash**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P0 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/services/ocr_service.dart`](file:///home/alucard/Project/scanvault/lib/services/ocr_service.dart)
    - [`lib/screens/ocr/ocr_screen.dart:49`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L49)
  - **Action Items:**
    1. Replace `google_mlkit_text_recognition` code in [`OcrService`](file:///home/alucard/Project/scanvault/lib/services/ocr_service.dart) with the ONNX Runtime `MethodChannel` implementation.
    2. Implement asset extraction to `getApplicationSupportDirectory() / ocr_models/` during first run.
    3. Remove `OcrService.dispose()` call from [`OcrScreen.dispose`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L49) to eliminate the fatal singleton disposal crash.
  - **Verification:** Open OCR screen, navigate back, scan another document; confirm OCR still works immediately without app restart.

- [ ] **Task 2.7: Connect Multilingual OCR to `CameraScreen` Smart Naming**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:** [`lib/screens/camera/camera_screen.dart:97-125`](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L97-L125)
  - **Action Items:**
    1. Ensure `cleanPath` is sanitized from `file://` prefix.
    2. Invoke `OcrService.extractText(cleanPath)` on first captured page.
    3. Pass recognized Indic or English text into [`SmartNamingService.analyzeContent`](file:///home/alucard/Project/scanvault/lib/services/smart_naming_service.dart).
  - **Verification:** Scan a Hindi receipt or bill; verify suggested title accurately reflects document keywords (e.g. "रसीद", "बिल", "बिजली").

- [ ] **Task 2.8: Unify Page OCR and Document-Level OCR State**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:** [`lib/screens/ocr/ocr_screen.dart:84-96`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart#L84-L96)
  - **Action Items:**
    1. In `_saveText`, update both `page.ocrText` and aggregate all pages into `document.ocrText`.
    2. Dispatch update via `ref.read(documentsProvider.notifier).updateDocument(...)`.
    3. Verify [`ShareOptionsDialog`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart#L91) enables "Include OCR Text" toggle immediately.
  - **Verification:** Extract text on page 1; open share dialog; verify OCR toggle is active and exported PDF contains OCR text.

---

### Phase 3: Core Scanner & Export Pipeline Remediation (Week 2)
**Goal:** Fix crashes in PDF and DOCX export pipelines, resolve aspect ratio distortions, eliminate main-isolate UI freezing during image filtering, generate true thumbnails, and add missing document editing actions.

- [ ] **Task 3.1: Unicode Google Noto Sans Font Integration in `PdfService`**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P0 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/services/pdf_service.dart:60-75, 112-132`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L60-L75)
    - `pubspec.yaml`, `assets/fonts/`
  - **Action Items:**
    1. Bundle Google Noto Sans Devanagari, Bengali, and Tamil font files or use `printing` package font provider (`PdfGoogleFonts.notoSansDevanagari()`, `PdfGoogleFonts.notoSans()`).
    2. Configure `pw.ThemeData.withFont(base: ..., bold: ...)` in [`PdfService.generatePdf`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L38).
    3. Handle empty pages exception by checking `imagePaths.isNotEmpty || includeOcrText`.
  - **Verification:** Export a Hindi or Tamil scanned document with OCR text to PDF; verify PDF compiles without font character exceptions.

- [ ] **Task 3.2: Fix DOCX Unicode Encoding (`codeUnits` Bug) & Empty Page Bounds**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P0 | **Complexity:** Low
  - **Affected Files:** [`lib/services/docx_service.dart:80, 92, 100, 297, 308, 339`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L80)
  - **Action Items:**
    1. Replace `Uint8List.fromList(documentXml.codeUnits)` with `utf8.encode(documentXml)` across all XML file insertions.
    2. Add guard for `exportedIndices.isEmpty` before evaluating `exportedIndices.last`.
  - **Verification:** Export a document with Indic script to DOCX; open in Microsoft Word / LibreOffice; verify Indian characters are crisp and corruption-free.

- [ ] **Task 3.3: Fix DOCX Fixed 4:3 Landscape Aspect Ratio Distortion**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:** [`lib/services/docx_service.dart:183-184`](file:///home/alucard/Project/scanvault/lib/services/docx_service.dart#L183-L184)
  - **Action Items:**
    1. Read original image dimensions using image header decoding.
    2. Calculate dynamic EMU dimensions (English Metric Units) preserving the true aspect ratio (portrait vs landscape) within max printable A4 bounds (max width ~5,400,000 EMU, max height ~7,500,000 EMU).
  - **Verification:** Export a portrait A4 scan to DOCX; verify the image is not squashed or stretched.

- [ ] **Task 3.4: Offload Image Filtering to Background Isolate (`FilterService`)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/services/filter_service.dart:11-26, 70-95`](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart#L11-L26)
    - [`lib/screens/editor/editor_screen.dart:56, 93`](file:///home/alucard/Project/scanvault/lib/screens/editor/editor_screen.dart#L56)
  - **Action Items:**
    1. Wrap pure-Dart image filter transformations in `Isolate.run(() => ...)` in [`FilterService.applyFilter`](file:///home/alucard/Project/scanvault/lib/services/filter_service.dart#L11).
    2. Move thumbnail preview generation in `generatePreviews` into a background isolate.
  - **Verification:** Select filters on a 12MP camera image; UI remains at 60 fps with zero frame drops or ANRs.

- [ ] **Task 3.5: Real Thumbnail Generation on Scan Capture**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:**
    - [`lib/screens/camera/camera_screen.dart:160`](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L160)
    - [`lib/core/utils/image_utils.dart:29`](file:///home/alucard/Project/scanvault/lib/core/utils/image_utils.dart#L29)
  - **Action Items:**
    1. In `CameraScreen`, call [`ImageUtils.generateThumbnail`](file:///home/alucard/Project/scanvault/lib/core/utils/image_utils.dart#L29) to downscale scan to 256x256 thumbnail.
    2. Save thumbnail to `thumbnails/` directory and assign path to `page.thumbnailPath`.
    3. Update [`HomeScreen`](file:///home/alucard/Project/scanvault/lib/screens/home/home_screen.dart) and grid views to load `thumbnailPath` instead of full 12-48MP raw image files.
  - **Verification:** Open home screen with 50 scanned documents; observe instant grid scrolling and memory usage drop from >300 MB to <50 MB.

- [ ] **Task 3.6: Single-Page Deletion & Page Reordering in Document Viewer**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:** [`lib/screens/document_viewer/document_viewer_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart)
  - **Action Items:**
    1. Add "Delete Current Page" action: confirms deletion, removes file from disk, updates `document.pages`, re-indexes remaining pages, and saves via `documentsProvider`.
    2. Add "Reorder Pages" bottom sheet modal using `ReorderableListView`.
  - **Verification:** Scan 3 pages; delete page 2; verify page 3 becomes page 2 without breaking document integrity.

- [ ] **Task 3.7: Connect Custom Storage Directory Preference**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:** [`lib/screens/camera/camera_screen.dart:133`](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart#L133)
  - **Action Items:**
    1. Read custom storage path configured in `StorageService` / `SharedPreferences` instead of hardcoding `getApplicationDocumentsDirectory() / 'ScanVault'`.
    2. Fallback gracefully if directory is inaccessible.
  - **Verification:** Change storage folder in Settings; capture new scan; confirm file is saved in custom directory.

---

### Phase 4: High-Value Privacy & Regional Differentiation (Week 3)
**Goal:** Deliver ScanVault's core unique value propositions: automated PII redaction for Indian identity proofs, true bilingual sandwich searchable PDFs, regional voice readout, encrypted PDF exports, and stealth decoy vault.

```mermaid
flowchart LR
    Scan["Identity Scan (Aadhaar / PAN)"] --> OCR["Indra OCR"]
    OCR --> Redact{"Safe Share Enabled?"}
    Redact -- Yes --> Regex["Detect PII (Aadhaar Verhoeff Checksum / PAN Regex)"]
    Regex --> Mask["Draw Redaction Mask over First 8 Digits"]
    Mask --> Export["Generate Redacted Image / PDF"]
    Redact -- No --> Standard["Standard Export"]
    style Mask fill:#ffcdd2,stroke:#c62828
```

- [ ] **Task 4.1: Smart PII Auto-Redaction ("Safe Share")**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:**
    - `lib/services/pii_redaction_service.dart` (New)
    - [`lib/screens/document_viewer/share_options_dialog.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart)
  - **Action Items:**
    1. Implement regex and checksum validators:
       - **Aadhaar Number:** `\b\d{4}\s?\d{4}\s?(\d{4})\b` validated via **Verhoeff algorithm**.
       - **PAN Number:** `\b[A-Z]{5}[0-9]{4}[A-Z]{1}\b`.
       - **Phone Numbers:** `\b(?:\+91[-\s]?)?[6-9]\d{9}\b`.
    2. Add "Mask Sensitive Data (सुरक्षित शेयर)" toggle to [`ShareOptionsDialog`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart).
    3. Render black redaction boxes over the first 8 digits of Aadhaar or PAN on the canvas before saving export.
  - **Verification:** Scan sample Aadhaar card; toggle "Mask Sensitive Data"; verify export masks the first 8 digits (`XXXX-XXXX-1234`).

- [ ] **Task 4.2: True Bilingual "Sandwich" Searchable PDFs**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** High
  - **Affected Files:** [`lib/services/pdf_service.dart`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart)
  - **Action Items:**
    1. Retrieve word/line bounding boxes from OCR detector (`det.onnx`).
    2. Overlay an invisible text layer directly behind the scanned page image using `pw.Text` with invisible color or rendering mode 3 (`PdfTextRenderingMode.neither`).
    3. Position each invisible text block at the normalized `(x, y, w, h)` coordinates corresponding to the word in the image.
  - **Verification:** Open generated PDF in Adobe Acrobat or Chrome; select and copy Indian text directly off the image layer.

- [ ] **Task 4.3: Regional Text-to-Speech (TTS) Voice Readout**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Low
  - **Affected Files:**
    - `pubspec.yaml` (add `flutter_tts: ^4.2.2`)
    - [`lib/screens/ocr/ocr_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart)
  - **Action Items:**
    1. Add "Listen (सुनें)" floating audio button to [`OcrScreen`](file:///home/alucard/Project/scanvault/lib/screens/ocr/ocr_screen.dart).
    2. Pass extracted text into `flutter_tts` using the device's native regional voice engine (Hindi, Bengali, Tamil, Telugu, Marathi, Gujarati, etc.).
    3. Highlight lines as they are read aloud.
  - **Verification:** Tap "Listen" on a Hindi utility bill; hear clear Devanagari speech output.

- [ ] **Task 4.4: Password-Protected & Encrypted PDF Exports**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/services/pdf_service.dart`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart)
    - [`lib/screens/document_viewer/share_options_dialog.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart)
  - **Action Items:**
    1. Add "Password Protect PDF" checkbox and password input field in [`ShareOptionsDialog`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart).
    2. Configure `PdfSecurityHandler` / standard encryption in [`PdfService.generatePdf`](file:///home/alucard/Project/scanvault/lib/services/pdf_service.dart#L38) with AES encryption flags.
  - **Verification:** Export encrypted PDF; open in Adobe Acrobat; verify prompt for password before viewing.

- [ ] **Task 4.5: Duress & Stealth Decoy Vault**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Medium
  - **Affected Files:**
    - [`lib/services/auth_service.dart`](file:///home/alucard/Project/scanvault/lib/services/auth_service.dart)
    - [`lib/screens/folders/folders_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/folders/folders_screen.dart)
  - **Action Items:**
    1. Allow user to configure an optional "Decoy PIN" in Security Settings.
    2. If primary PIN entered: unlock confidential documents.
    3. If decoy PIN entered: display dummy public documents (sample receipts/manuals); confidential vaults remain completely invisible.
  - **Verification:** Enter Decoy PIN; verify confidential folders are hidden with zero UI indication of their existence.

- [ ] **Task 4.6: App Switcher Privacy Blur (Incognito Preview)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Low
  - **Affected Files:**
    - `android/app/src/main/kotlin/com/unaveragedevs/scanvault/MainActivity.kt`
    - `ios/Runner/AppDelegate.swift`
  - **Action Items:**
    1. Android: Call `window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)`.
    2. iOS: Add privacy blur overlay in `applicationWillResignActive`.
  - **Verification:** Switch to Android Recents or iOS App Switcher; verify app preview card is blurred/blacked out.

---

### Phase 5: Business Intelligence & AirVault P2P Transfer (Week 3 - Week 4)
**Goal:** Introduce document intelligence for Indian financial artifacts (UPI, GST) and friction-free cross-device transfer without cloud dependency.

```mermaid
sequenceDiagram
    autonumber
    participant Phone as ScanVault App (Shelf HTTP Server)
    participant QR as Phone Screen (QR Code + PIN)
    participant PC as Laptop Browser (Chrome/Safari)

    Phone->>Phone: Start local HTTP server on port 8080
    Phone->>QR: Display QR code (http://192.168.1.34:8080) & 6-digit PIN
    PC->>Phone: Scan QR / Open IP in browser
    PC->>Phone: Submit 6-digit session PIN
    Phone-->>PC: Serve AirVault Web UI
    PC->>Phone: Download Selected Scans / Upload Documents
    Phone-->>PC: Stream files at full local Wi-Fi speed (50-100 MB/s)
```

- [ ] **Task 5.1: "AirVault" Offline Local P2P Wi-Fi Transfer (Phone ↔ PC)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:**
    - `lib/services/airvault_service.dart` (New)
    - `lib/screens/airvault/airvault_screen.dart` (New)
    - `pubspec.yaml` (add `shelf: ^1.4.2`, `shelf_router: ^1.1.4`, `qr_flutter: ^4.1.0`)
  - **Action Items:**
    1. Create embedded local HTTP server running on random port or 8080 over local Wi-Fi/hotspot.
    2. Generate single-use 6-digit session PIN and QR code containing IP address.
    3. Serve lightweight web portal allowing PC browser to view, download PDFs, or upload documents directly to phone storage.
  - **Verification:** Open QR link on PC browser; enter PIN; download 50-page PDF at full local Wi-Fi speeds without internet access.

- [ ] **Task 5.2: UPI & Digital Payment Receipt Extractor**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P1 | **Complexity:** Medium
  - **Affected Files:**
    - `lib/services/upi_parser_service.dart` (New)
    - [`lib/screens/document_viewer/document_viewer_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart)
  - **Action Items:**
    1. Parse OCR text for:
       - **Amount:** Currency symbol detection (`₹`, `Rs`, `INR`).
       - **UTR / UPI Ref ID:** 12-digit number (`\b\d{12}\b` near keywords "UTR", "UPI Ref").
       - **Timestamp & Merchant / VPA:** (`username@okaxis`, `merchant@upi`).
    2. Render interactive action card with "Copy UTR" button above the document viewer.
  - **Verification:** Scan a Google Pay / PhonePe transaction receipt; verify 12-digit UTR is extracted with one-tap copy button.

- [ ] **Task 5.3: GST Invoice Validator & Tax Breakdown**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Medium
  - **Affected Files:**
    - `lib/services/gst_parser_service.dart` (New)
    - [`lib/screens/document_viewer/document_viewer_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart)
  - **Action Items:**
    1. Detect 15-character GST numbers (`\b\d{2}[A-Z]{5}\d{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}\b`) and validate checksum.
    2. Parse taxable value, CGST/SGST/IGST breakdown, and total invoice value.
    3. Add one-tap action to verify GSTIN status on the official portal via `url_launcher`.
  - **Verification:** Scan a tax invoice; verify GSTIN and tax breakdown are displayed in summary card.

- [ ] **Task 5.4: "Scan-to-Excel" Automated Expense Bookkeeper**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Medium
  - **Affected Files:**
    - `lib/services/excel_export_service.dart` (New)
    - `pubspec.yaml` (add `excel: ^4.0.6`)
  - **Action Items:**
    1. Select multiple receipt scans in gallery/folder.
    2. Parse Date, Vendor Name, Category, Tax, and Amount across all selected scans.
    3. Generate `.xlsx` spreadsheet with formatted header summary and itemized rows.
  - **Verification:** Batch export 10 receipts to Excel; open `.xlsx` file; verify table rows and auto-sum formula.

- [ ] **Task 5.5: Government & Portal Upload Helper (Target Size Slider & Watermark)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Medium
  - **Affected Files:** [`lib/screens/document_viewer/share_options_dialog.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/share_options_dialog.dart)
  - **Action Items:**
    1. Add target file size selector: `100 KB`, `200 KB`, `500 KB`, `Max Quality`.
    2. Implement dynamic JPEG compression and downscaling loop to strictly guarantee file output size under target threshold.
    3. Add custom diagonal text watermark option (e.g. "FOR VISA SUBMISSION ONLY - 2026-10-31").
  - **Verification:** Export a 5-page document with "< 200 KB" selected; verify output PDF file size is <= 200 KB.

- [ ] **Task 5.6: ID Card 2-in-1 Capture Mode (Front + Back)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Medium
  - **Affected Files:** [`lib/screens/camera/camera_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/camera/camera_screen.dart)
  - **Action Items:**
    1. Add dedicated "ID Card" capture mode in camera UI.
    2. Guide user: "Scan Front Side", then automatically prompt "Scan Back Side".
    3. Automatically stitch and center both sides onto a single standard A4 page layout ready for printing.
  - **Verification:** Scan an ID card; confirm output is a single page with Front and Back neatly aligned.

---

### Phase 6: Edge AI, QoL Delight & System Polish (Month 2)
**Goal:** Integrate on-device local document Q&A, calendar due date reminders, encrypted vault backups, and clean repository dead code.

- [ ] **Task 6.1: On-Device Document Q&A via Quantized SLM (Gemma Nano / SmolLM)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P3 | **Complexity:** High
  - **Affected Files:**
    - `lib/services/llm_service.dart` (New)
    - `lib/screens/chat/document_chat_screen.dart` (New)
  - **Action Items:**
    1. Integrate MediaPipe GenAI or `llama_cpp_dart` with 4-bit quantized model (e.g., SmolLM 1.7B or Gemma 2B Nano).
    2. Feed extracted Indra OCR text into the model context.
    3. Provide chat interface for querying clauses, milestones, or questions 100% offline.
  - **Verification:** Ask questions about a scanned contract; receive accurate answers with zero network calls.

- [ ] **Task 6.2: 1-Tap Multilingual Document Summarizer**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P3 | **Complexity:** High
  - **Affected Files:** `lib/screens/document_viewer/document_viewer_screen.dart`
  - **Action Items:**
    1. Add "Summarize" button: condenses multi-page documents into 3 actionable bullet points.
    2. Allow target summary language selection (English, Hindi, Marathi, etc.).
  - **Verification:** Summarize a 4-page notice into 3 bullet points.

- [ ] **Task 6.3: Calendar & Due Date Reminder Integration**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P3 | **Complexity:** Low
  - **Affected Files:** [`lib/screens/document_viewer/document_viewer_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/document_viewer/document_viewer_screen.dart)
  - **Action Items:**
    1. Parse due dates, expiry dates, or renewal dates from utility bills and policies.
    2. Display 1-tap "Add to Calendar" button using `add_2_calendar` or `url_launcher`.
  - **Verification:** Scan electricity bill; tap reminder button; verify calendar event opens with due date and bill amount.

- [ ] **Task 6.4: Local Encrypted Vault Backup & Restore (`.scanvault`)**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Medium
  - **Affected Files:**
    - `lib/services/backup_service.dart` (New)
    - [`lib/screens/settings/settings_screen.dart`](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart)
  - **Action Items:**
    1. Create password-protected encrypted zip archive (`.scanvault`) containing SQLite database and scanned media.
    2. Implement restore pipeline with password validation and database migration.
  - **Verification:** Export `.scanvault` backup; clear app data; restore from backup; verify all folders, tags, and encrypted documents reappear.

- [ ] **Task 6.5: AdMob Native Ad Fix & Cleanup**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Low
  - **Affected Files:**
    - [`lib/services/ad_service.dart:43-50`](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L43-L50)
    - [`lib/screens/settings/settings_screen.dart:162-189`](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L162-L189)
  - **Action Items:**
    1. Remove `factoryId: 'listTile'` from [`AdService.loadNativeAd`](file:///home/alucard/Project/scanvault/lib/services/ad_service.dart#L41) to resolve native factory conflict.
    2. In [`SettingsScreen`](file:///home/alucard/Project/scanvault/lib/screens/settings/settings_screen.dart#L162), hide the ad widget completely when loading fails instead of showing a permanent loading spinner.
  - **Verification:** Open settings offline; verify no infinite spinner is displayed.

- [ ] **Task 6.6: Wire or Remove Dead Code & Hygiene Cleanup**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Low
  - **Affected Files:**
    - [`lib/core/utils/file_utils.dart`](file:///home/alucard/Project/scanvault/lib/core/utils/file_utils.dart)
    - [`lib/core/constants/strings.dart`](file:///home/alucard/Project/scanvault/lib/core/constants/strings.dart)
    - [`lib/core/constants/colors.dart`](file:///home/alucard/Project/scanvault/lib/core/constants/colors.dart)
    - `pubspec.yaml` (`image_cropper`)
  - **Action Items:**
    1. Wire [`image_cropper`](file:///home/alucard/Project/scanvault/pubspec.yaml#L25) into [`EditorScreen`](file:///home/alucard/Project/scanvault/lib/screens/editor/editor_screen.dart) for real edge cropping, or remove dependency.
    2. Remove unused `FileUtils`, `AppStrings`, and `AppColors`.
    3. Replace hardcoded user-facing English strings in [`HomeScreen`](file:///home/alucard/Project/scanvault/lib/screens/home/home_screen.dart) and [`FoldersScreen`](file:///home/alucard/Project/scanvault/lib/screens/folders/folders_screen.dart) with `AppLocalizations`.
  - **Verification:** Run `flutter analyze`; confirm clean codebase with no dead file references.

- [ ] **Task 6.7: Persist User Theme & Locale Settings**
  - **Status:** `[NOT STARTED]`
  - **Priority:** P2 | **Complexity:** Low
  - **Affected Files:**
    - [`lib/providers/theme_provider.dart:9-28`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L9-L28)
    - [`lib/providers/locale_provider.dart:12`](file:///home/alucard/Project/scanvault/lib/providers/locale_provider.dart#L12)
  - **Action Items:**
    1. Wire [`ThemeModeNotifier`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L9) and [`SystemColorNotifier`](file:///home/alucard/Project/scanvault/lib/providers/theme_provider.dart#L22) to read and write values to `SharedPreferences`.
    2. Default locale to `PlatformDispatcher.instance.locale` on initial launch.
  - **Verification:** Switch to Dark Theme and Tamil locale; restart app; verify dark theme and Tamil locale persist.

---

## 4. Verification & Testing Matrix

| Test Suite / Scope | Target Command / Method | Expected Passing Metric |
| :--- | :--- | :--- |
| **Unit & Widget Tests** | `flutter test` | 100% pass; 0 errors; all providers initialized inside `ProviderScope`. |
| **Static Analysis** | `flutter analyze` | 0 issues found; zero warnings or style lints. |
| **Model Verification** | File size inspection | `det_int8.onnx` < 300 KB, `rec_world_int8.onnx` < 3.0 MB. |
| **English / Latin OCR** | Scan English invoice | Accurate word recognition; latency < 250ms. |
| **Devanagari OCR** | Scan Hindi utility bill | Correct conjuncts (`क्ष`, `त्र`, `ज्ञ`) and matras; 0 tofu boxes. |
| **Dravidian OCR** | Scan Tamil & Telugu contracts | Correct glyph segmentation and word spacing. |
| **Eastern Indic OCR** | Scan Bengali & Gujarati certificates | Clean character decoding with correct vowels. |
| **Encrypted Document Lifecycle** | Lock folder -> View -> Move -> Export | Image loads via memory; export succeeds; move updates encryption state. |
| **Stress & Memory Test** | 20 consecutive scans on device | Peak RAM < 120 MB; zero native JNI tensor memory leaks. |
| **AirVault P2P Transfer** | Local Wi-Fi transfer to PC | 50 MB PDF downloads in < 2 seconds with zero internet connection. |
| **PII Redaction Test** | Export Aadhaar card with "Safe Share" | First 8 digits redacted with black box; Verhoeff checksum validated. |

---

## 5. Execution Tracking Log

Use this section to record implementation updates, pull requests, and commit hashes as tasks are executed.

| Date | Phase | Task ID | Description | Contributor / Agent | Status |
| :---: | :---: | :---: | :--- | :---: | :---: |
| 2026-10-31 | — | — | Master implementation plan created (`plan.md`) | Antigravity | Baseline |
| 2026-10-31 | Phase 0 | Task 0.1 | Test suite fix with ProviderScope mock harness (`widget_test.dart`) | Antigravity | Complete |
| 2026-10-31 | Phase 0 | Task 0.2 | Resolved all static analyzer warnings (`database_service.dart`, `share_options_dialog.dart`) | Antigravity | Complete |
| 2026-10-31 | Phase 0 | Task 0.3 | Added missing iOS permissions (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSFaceIDUsageDescription`) | Antigravity | Complete |
| 2026-10-31 | Phase 0 | Task 0.4 | Guarded AdService against desktop/web platform crashes & removed factoryId conflict | Antigravity | Complete |
| 2026-10-31 | Phase 0 | Task 0.5 | Added biometric and vibration permissions to AndroidManifest.xml | Antigravity | Complete |
| 2026-10-31 | Phase 0 | Task 0.6 | Sanitized cache deletion to clear directory contents instead of deleting folder | Antigravity | Complete |
| 2026-10-31 | Phase 1 | Task 1.1 | Implemented in-memory streaming decryption (DecryptedImage, EncryptionService.loadImageBytes) | Antigravity | Complete |
| 2026-10-31 | Phase 1 | Task 1.2 | Connected in-memory decryption bridge to PdfService & DocxService export pipelines | Antigravity | Complete |
| 2026-10-31 | Phase 1 | Task 1.3 | Built safe document migration between folders with auto disk encrypt/decrypt | Antigravity | Complete |
| 2026-10-31 | Phase 1 | Task 1.4 | Automated cryptographic key lifecycle & folder deletion cleanup with document preservation | Antigravity | Complete |
| 2026-10-31 | Phase 1 | Task 1.5 | Enforced SQLite PRAGMA foreign_keys = ON; in DatabaseService.initialize() | Antigravity | Complete |
| 2026-10-31 | Phase 1 | Task 1.6 | Wrapped mutations in atomic transactions & eliminated N+1 queries with batch loading | Antigravity | Complete |
| *TBD* | Phase 2 | Task 2.1 | Model weights download & INT8 quantization | — | Pending |
| *TBD* | Phase 2 | Task 2.3 | Implement native Android `IndraOcrEngine.kt` | — | Pending |
