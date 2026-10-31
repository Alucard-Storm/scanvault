import 'dart:io';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
// import 'package:path/path.dart' as p; // analyzed as unused
// import 'package:path_provider/path_provider.dart'; // analyzed as unused
// import 'package:permission_handler/permission_handler.dart'; // analyzed as unused
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../models/document.dart';
import '../../providers/document_provider.dart';
import '../../services/pdf_service.dart';
import '../../services/docx_service.dart';
import '../../services/export_service.dart';
import '../../services/encryption_service.dart';
import '../../widgets/decrypted_image.dart';

import '../../services/storage_service.dart';
import '../tags/tags_sheet.dart';
import 'share_options_dialog.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/folder_icons.dart';

class DocumentViewerScreen extends ConsumerStatefulWidget {
  final String documentId;

  const DocumentViewerScreen({
    super.key,
    required this.documentId,
  });

  @override
  ConsumerState<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  late PageController _pageController;
  int _currentPageIndex = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _addPage(Document document) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      final options = DocumentScannerOptions(
        documentFormats: {DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 100,
      );

      final documentScanner = DocumentScanner(options: options);
      try {
        final result = await documentScanner.scanDocument();

        if (!mounted) return;

        final images = result.images;
        if (images != null && images.isNotEmpty) {
          // Move to persistent storage and update document
          var currentPages = [...document.pages];
        
        // Actually, let's stick to what was there but adapted
        for (final scannedPath in images) {
             final cleanPath = scannedPath.replaceFirst('file://', '');
             final sourceFile = File(cleanPath);
             
             if (!await sourceFile.exists()) continue;

             final fileName = '${document.id}_page_${currentPages.length + 1}_${DateTime.now().millisecondsSinceEpoch}.jpg';
             final newPath = await ref.read(storageServiceProvider).getFilePath(fileName);
             
             await sourceFile.copy(newPath);

             final newPage = ScannedPage(
               id: const Uuid().v4(),
               imagePath: newPath,
               pageNumber: currentPages.length + 1,
               appliedFilter: FilterType.original,
             );
             currentPages.add(newPage);
        }

        final updatedDoc = document.copyWith(
          pages: currentPages,
          modifiedAt: DateTime.now(),
        );

        await ref.read(documentsProvider.notifier).updateDocument(updatedDoc);
        
        if (mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(AppLocalizations.of(context)!.pagesAdded(images.length.toString()))),
            );
        }
      }
      } finally {
        documentScanner.close();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.pageAddFailed(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _extractText(Document document) async {
    final page = document.pages[_currentPageIndex];
    
    // Check if we already have text
    if (page.ocrText != null && page.ocrText!.isNotEmpty) {
       context.pushNamed(
        'ocr',
        pathParameters: {'documentId': document.id},
        extra: {
          'imageUrl': page.processedImagePath ?? page.imagePath,
          'initialText': page.ocrText,
          'pageId': page.id,
        },
      );
      return;
    }

    // Otherwise, we can extract it in the new screen or here. 
    // The new screen handles extraction if initialText is null.
    context.pushNamed(
      'ocr',
      pathParameters: {'documentId': document.id},
      extra: {
        'imageUrl': page.processedImagePath ?? page.imagePath,
        'pageId': page.id,
      },
    );
  }

  void _shareDocument(Document document) async {
    if (_isProcessing) return;

    // Show options dialog
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ShareOptionsDialog(document: document),
    );

    if (result == null) return; // Cancelled

    setState(() => _isProcessing = true);

    try {
      final format = result['format'] as ExportFormat;
      final includeOcr = result['includeOcr'] as bool;
      final selectedIndices = result['selectedIndices'] as List<int>;

      switch (format) {
        case ExportFormat.pdf:
          final pdfPath = await PdfService.generatePdf(
            document,
            includeOcrText: includeOcr,
            selectedPageIndices: selectedIndices,
          );
          await Share.shareXFiles([XFile(pdfPath)], text: document.name);
          break;
        
        case ExportFormat.docx:
          final docxPath = await DocxService.generateDocx(
            document,
            includeOcrText: includeOcr,
            selectedPageIndices: selectedIndices,
          );
          await Share.shareXFiles([XFile(docxPath)], text: document.name);
          break;
        
        case ExportFormat.image:
          await ExportService.shareImages(
            document,
            selectedPageIndices: selectedIndices,
          );
          break;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.exportFailed(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _moveToFolder(Document document) async {
    final folders = ref.read(foldersProvider).valueOrNull ?? [];
    
    if (folders.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.noFoldersAvailable)),
        );
      }
      return;
    }

    final filePaths = <String>[];
    for (final p in document.pages) {
      filePaths.add(p.imagePath);
      if (p.processedImagePath != null) filePaths.add(p.processedImagePath!);
    }
    if (document.thumbnailPath != null) filePaths.add(document.thumbnailPath!);

    final currentFolder = folders.where((f) => f.id == document.folderId).firstOrNull;
    final sourceIsLocked = currentFolder?.isLocked ?? false;

    await showDialog(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(l10n.moveToFolder),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: folders.length + 1, // +1 for "None" (remove from folder)
              itemBuilder: (context, index) {
                if (index == 0) {
                  return ListTile(
                    leading: const Icon(Icons.folder_off),
                    title: Text(l10n.moveToRoot),
                    onTap: () async {
                      Navigator.pop(context);
                      setState(() => _isProcessing = true);
                      try {
                        await EncryptionService.migrateDocumentFiles(
                          filePaths: filePaths,
                          sourceFolderId: document.folderId,
                          sourceFolderIsLocked: sourceIsLocked,
                          targetFolderId: null,
                          targetFolderIsLocked: false,
                        );
                        await ref.read(documentsProvider.notifier).updateDocument(
                          document.copyWith(folderId: null),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.movedToRoot)),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to move: $e')),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _isProcessing = false);
                      }
                    },
                  );
                }
                
                final folder = folders[index - 1];
                return ListTile(
                  leading: Icon(
                    FolderIcons.getIconData(folder.iconName, folder.name),
                    color: Color(folder.colorValue),
                  ),
                  title: Text(folder.name),
                  onTap: () async {
                    Navigator.pop(context);
                    setState(() => _isProcessing = true);
                    try {
                      await EncryptionService.migrateDocumentFiles(
                        filePaths: filePaths,
                        sourceFolderId: document.folderId,
                        sourceFolderIsLocked: sourceIsLocked,
                        targetFolderId: folder.id,
                        targetFolderIsLocked: folder.isLocked,
                      );
                      await ref.read(documentsProvider.notifier).updateDocument(
                        document.copyWith(folderId: folder.id),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.movedTo(folder.name))),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to move: $e')),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _isProcessing = false);
                    }
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
          ],
        );
      }
    );
  }

  void _deleteCurrentPage(Document document) async {
    final l10n = AppLocalizations.of(context)!;
    if (document.pages.length <= 1) {
      _deleteDocument(document);
      return;
    }

    final pageIndex = _currentPageIndex;
    final page = document.pages[pageIndex];

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Page ${pageIndex + 1}?'),
        content: const Text('Are you sure you want to delete this page? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      final imageFile = File(page.imagePath);
      if (await imageFile.exists()) {
        try { await imageFile.delete(); } catch (_) {}
      }
      if (page.processedImagePath != null) {
        final processedFile = File(page.processedImagePath!);
        if (await processedFile.exists()) {
          try { await processedFile.delete(); } catch (_) {}
        }
      }

      final remainingPages = <ScannedPage>[];
      int newPageNum = 1;
      for (int i = 0; i < document.pages.length; i++) {
        if (i == pageIndex) continue;
        remainingPages.add(document.pages[i].copyWith(pageNumber: newPageNum++));
      }

      String? newThumbnail = document.thumbnailPath;
      if (document.thumbnailPath == page.imagePath || document.thumbnailPath == page.processedImagePath) {
        newThumbnail = remainingPages.first.processedImagePath ?? remainingPages.first.imagePath;
      }

      final aggregatedOcr = remainingPages
          .where((p) => p.ocrText != null && p.ocrText!.trim().isNotEmpty)
          .map((p) => p.ocrText!.trim())
          .join('\n\n');

      final updatedDoc = document.copyWith(
        pages: remainingPages,
        thumbnailPath: newThumbnail,
        ocrText: aggregatedOcr.isNotEmpty ? aggregatedOcr : null,
      );

      await ref.read(documentsProvider.notifier).updateDocument(updatedDoc);

      if (mounted) {
        final nextIndex = pageIndex >= remainingPages.length ? remainingPages.length - 1 : pageIndex;
        setState(() {
          _currentPageIndex = nextIndex;
          _isProcessing = false;
        });
        if (_pageController.hasClients) {
          _pageController.jumpToPage(nextIndex);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Page deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete page: $e')),
        );
      }
    }
  }

  void _showReorderPagesModal(Document document) {
    if (document.pages.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document must have at least 2 pages to reorder')),
      );
      return;
    }

    final pages = List<ScannedPage>.from(document.pages);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Reorder Pages', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          TextButton(
                            onPressed: () async {
                              Navigator.pop(sheetContext);
                              final renumbered = <ScannedPage>[];
                              for (int i = 0; i < pages.length; i++) {
                                renumbered.add(pages[i].copyWith(pageNumber: i + 1));
                              }
                              final updatedDoc = document.copyWith(pages: renumbered);
                              await ref.read(documentsProvider.notifier).updateDocument(updatedDoc);
                            },
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ReorderableListView.builder(
                        itemCount: pages.length,
                        // ignore: deprecated_member_use
                        onReorder: (oldIndex, newIndex) {
                          setModalState(() {
                            if (oldIndex < newIndex) {
                              newIndex -= 1;
                            }
                            final item = pages.removeAt(oldIndex);
                            pages.insert(newIndex, item);
                          });
                        },
                        itemBuilder: (context, index) {
                          final page = pages[index];
                          final imgPath = page.processedImagePath ?? page.imagePath;
                          return ListTile(
                            key: ValueKey(page.id),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: DecryptedImage(
                                  imagePath: imgPath,
                                  folderId: document.folderId,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            title: Text('Page ${index + 1}'),
                            subtitle: page.ocrText != null && page.ocrText!.isNotEmpty
                                ? Text(page.ocrText!, maxLines: 1, overflow: TextOverflow.ellipsis)
                                : null,
                            trailing: const Icon(Icons.drag_handle),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _deleteDocument(Document document) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteDocumentTitle),
        content: Text(l10n.deleteConfirmation(document.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    
    if (confirm == true && mounted) {
      await ref.read(documentsProvider.notifier).deleteDocument(document.id);
      if (mounted) context.pop();
    }
  }

  void _showTags(Document document) {
    showModalBottomSheet(
        context: context,
        builder: (context) => TagsSheet(
          isSelectionMode: true,
          selectedTagIds: document.tagIds,
          onTagSelected: (tagId) async {
            final currentTags = Set<String>.from(document.tagIds);
            if (currentTags.contains(tagId)) {
              currentTags.remove(tagId);
            } else {
              currentTags.add(tagId);
            }
            
            await ref.read(documentsProvider.notifier).updateDocument(
              document.copyWith(tagIds: currentTags.toList()),
            );
          },
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final document = ref.watch(documentsProvider.notifier).getDocumentById(widget.documentId);
    final l10n = AppLocalizations.of(context)!;

    if (document == null) {
      return Scaffold(
        body: Center(child: Text(l10n.documentNotFound)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(document.name),
      ),
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: document.pages.length,
                  onPageChanged: (index) {
                    setState(() => _currentPageIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final page = document.pages[index];
                    // Use processed image if available, otherwise original
                    // If filter is original, processed might be null or same as original
                    final imagePath = page.processedImagePath ?? page.imagePath;
                    final imageWidget = DecryptedImage(
                      imagePath: imagePath,
                      folderId: document.folderId,
                      fit: BoxFit.contain,
                    );
                    
                    return InteractiveViewer(
                      child: index == 0 
                          ? Hero(tag: 'doc_thumb_${document.id}', child: imageWidget)
                          : imageWidget,
                    );
                  },
                ),
              ),
            ],
          ),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Chip(
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.9),
                label: Text(
                  l10n.pageCount((_currentPageIndex + 1).toString(), document.pages.length.toString()),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(Icons.share_outlined),
              onPressed: () => _shareDocument(document),
              tooltip: l10n.share,
            ),
             IconButton(
              icon: const Icon(Icons.crop_rotate), // changed from edit to crop/edit visual
              onPressed: () {
                 final page = document.pages[_currentPageIndex];
                 context.pushNamed(
                   'editor',
                   pathParameters: {'pageId': page.id},
                   extra: page.imagePath,
                 );
              },
              tooltip: l10n.editPage,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteCurrentPage(document),
              tooltip: 'Delete Current Page',
            ),
            FloatingActionButton(
              heroTag: 'add_page_fab',
              elevation: 0,
              onPressed: () => _addPage(document),
              tooltip: l10n.addPage,
              child: const Icon(Icons.add_a_photo_outlined),
            ),
            IconButton(
              icon: const Icon(Icons.reorder),
              onPressed: () => _showReorderPagesModal(document),
              tooltip: 'Reorder Pages',
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: l10n.moreOptions,
              onSelected: (value) {
                switch (value) {
                  case 'ocr':
                    _extractText(document);
                    break;
                  case 'tags':
                    _showTags(document);
                    break;
                  case 'folder':
                    _moveToFolder(document);
                    break;
                  case 'delete_doc':
                    _deleteDocument(document);
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'ocr',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.text_fields),
                    title: Text(l10n.ocr),
                  ),
                ),
                PopupMenuItem(
                  value: 'tags',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.label_outline),
                    title: Text(l10n.tags),
                  ),
                ),
                PopupMenuItem(
                  value: 'folder',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_open),
                    title: Text(l10n.moveToFolder),
                  ),
                ),
                PopupMenuItem(
                  value: 'delete_doc',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
                    title: Text(l10n.delete, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
