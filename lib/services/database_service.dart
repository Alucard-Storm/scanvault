import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/document.dart';
import '../models/folder.dart';
import '../models/tag.dart';
import 'encryption_service.dart';

/// Database service for local storage operations
class DatabaseService {
  static Database? _database;
  static const _uuid = Uuid();

  /// Initialize the database
  static Future<void> initialize() async {
    if (_database != null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDir.path, 'scanvault.db');

    _database = await openDatabase(
      dbPath,
      version: 2, // Increment version for migration
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create database tables
  static Future<void> _onCreate(Database db, int version) async {
    // Documents table
    await db.execute('''
      CREATE TABLE documents (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        modified_at INTEGER NOT NULL,
        folder_id TEXT,
        ocr_text TEXT,
        thumbnail_path TEXT,
        FOREIGN KEY (folder_id) REFERENCES folders(id) ON DELETE SET NULL
      )
    ''');

    // Pages table
    await db.execute('''
      CREATE TABLE pages (
        id TEXT PRIMARY KEY,
        document_id TEXT NOT NULL,
        image_path TEXT NOT NULL,
        processed_image_path TEXT,
        page_number INTEGER NOT NULL,
        applied_filter TEXT DEFAULT 'original',
        ocr_text TEXT,
        FOREIGN KEY (document_id) REFERENCES documents(id) ON DELETE CASCADE
      )
    ''');

    // Folders table
    await db.execute('''
      CREATE TABLE folders (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_name TEXT,
        color_value INTEGER DEFAULT 16752507,
        created_at INTEGER NOT NULL,
        is_locked INTEGER DEFAULT 0
      )
    ''');

    // Tags table
    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_value INTEGER DEFAULT 8150271
      )
    ''');

    // Document-Tags junction table
    await db.execute('''
      CREATE TABLE document_tags (
        document_id TEXT NOT NULL,
        tag_id TEXT NOT NULL,
        PRIMARY KEY (document_id, tag_id),
        FOREIGN KEY (document_id) REFERENCES documents(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');

    // Create indexes
    await db.execute(
        'CREATE INDEX idx_documents_folder ON documents(folder_id)');
    await db.execute(
        'CREATE INDEX idx_pages_document ON pages(document_id)');
  }

  /// Handle database migrations
  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add is_locked column to folders table
      await db.execute('ALTER TABLE folders ADD COLUMN is_locked INTEGER DEFAULT 0');
    }
  }

  /// Get database instance
  static Database get db {
    if (_database == null) {
      throw StateError('Database not initialized. Call initialize() first.');
    }
    return _database!;
  }

  /// Generate a new UUID
  static String generateId() => _uuid.v4();

  // ============ Document Operations ============

  /// Insert a new document
  static Future<void> insertDocument(Document document) async {
    await db.transaction((txn) async {
      await txn.insert('documents', {
        'id': document.id,
        'name': document.name,
        'created_at': document.createdAt.millisecondsSinceEpoch,
        'modified_at': document.modifiedAt.millisecondsSinceEpoch,
        'folder_id': document.folderId,
        'ocr_text': document.ocrText,
        'thumbnail_path': document.thumbnailPath,
      });

      // Insert pages
      for (final page in document.pages) {
        await txn.insert('pages', {
          'id': page.id,
          'document_id': document.id,
          'image_path': page.imagePath,
          'processed_image_path': page.processedImagePath,
          'page_number': page.pageNumber,
          'applied_filter': page.appliedFilter.name,
          'ocr_text': page.ocrText,
        });
      }

      // Insert tag associations
      for (final tagId in document.tagIds) {
        await txn.insert('document_tags', {
          'document_id': document.id,
          'tag_id': tagId,
        });
      }
    });
  }

  /// Get all documents (optimized to eliminate N+1 queries)
  static Future<List<Document>> getAllDocuments() async {
    final docs = await db.query('documents', orderBy: 'modified_at DESC');
    if (docs.isEmpty) return [];

    // Fetch all pages and tag mappings in two batch queries
    final allPagesRaw = await db.query('pages', orderBy: 'page_number ASC');
    final allTagsRaw = await db.query('document_tags');

    // Group pages by document_id
    final pagesByDoc = <String, List<ScannedPage>>{};
    for (final p in allPagesRaw) {
      final docId = p['document_id'] as String;
      pagesByDoc.putIfAbsent(docId, () => []).add(ScannedPage(
        id: p['id'] as String,
        imagePath: p['image_path'] as String,
        processedImagePath: p['processed_image_path'] as String?,
        pageNumber: p['page_number'] as int,
        appliedFilter: FilterType.values.firstWhere(
          (f) => f.name == p['applied_filter'],
          orElse: () => FilterType.original,
        ),
        ocrText: p['ocr_text'] as String?,
      ));
    }

    // Group tagIds by document_id
    final tagIdsByDoc = <String, List<String>>{};
    for (final t in allTagsRaw) {
      final docId = t['document_id'] as String;
      tagIdsByDoc.putIfAbsent(docId, () => []).add(t['tag_id'] as String);
    }

    return docs.map((doc) {
      final id = doc['id'] as String;
      return Document(
        id: id,
        name: doc['name'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(doc['created_at'] as int),
        modifiedAt:
            DateTime.fromMillisecondsSinceEpoch(doc['modified_at'] as int),
        folderId: doc['folder_id'] as String?,
        ocrText: doc['ocr_text'] as String?,
        thumbnailPath: doc['thumbnail_path'] as String?,
        pages: pagesByDoc[id] ?? [],
        tagIds: tagIdsByDoc[id] ?? [],
      );
    }).toList();
  }

  /// Get a document by ID
  static Future<Document?> getDocument(String id) async {
    final docs = await db.query('documents', where: 'id = ?', whereArgs: [id]);
    if (docs.isEmpty) return null;

    final doc = docs.first;
    final pages = await getPagesForDocument(id);
    final tagIds = await getTagIdsForDocument(id);

    return Document(
      id: doc['id'] as String,
      name: doc['name'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(doc['created_at'] as int),
      modifiedAt:
          DateTime.fromMillisecondsSinceEpoch(doc['modified_at'] as int),
      folderId: doc['folder_id'] as String?,
      ocrText: doc['ocr_text'] as String?,
      thumbnailPath: doc['thumbnail_path'] as String?,
      pages: pages,
      tagIds: tagIds,
    );
  }

  /// Get documents in a specific folder (batch optimized)
  static Future<List<Document>> getDocumentsInFolder(String folderId) async {
    final docs = await db.query(
      'documents',
      where: 'folder_id = ?',
      whereArgs: [folderId],
      orderBy: 'modified_at DESC',
    );
    if (docs.isEmpty) return [];

    final docIds = docs.map((d) => "'${d['id']}'").join(',');
    final pagesRaw = await db.rawQuery(
      'SELECT * FROM pages WHERE document_id IN ($docIds) ORDER BY page_number ASC',
    );
    final tagsRaw = await db.rawQuery(
      'SELECT * FROM document_tags WHERE document_id IN ($docIds)',
    );

    final pagesByDoc = <String, List<ScannedPage>>{};
    for (final p in pagesRaw) {
      final docId = p['document_id'] as String;
      pagesByDoc.putIfAbsent(docId, () => []).add(ScannedPage(
        id: p['id'] as String,
        imagePath: p['image_path'] as String,
        processedImagePath: p['processed_image_path'] as String?,
        pageNumber: p['page_number'] as int,
        appliedFilter: FilterType.values.firstWhere(
          (f) => f.name == p['applied_filter'],
          orElse: () => FilterType.original,
        ),
        ocrText: p['ocr_text'] as String?,
      ));
    }

    final tagIdsByDoc = <String, List<String>>{};
    for (final t in tagsRaw) {
      final docId = t['document_id'] as String;
      tagIdsByDoc.putIfAbsent(docId, () => []).add(t['tag_id'] as String);
    }

    return docs.map((doc) {
      final id = doc['id'] as String;
      return Document(
        id: id,
        name: doc['name'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(doc['created_at'] as int),
        modifiedAt:
            DateTime.fromMillisecondsSinceEpoch(doc['modified_at'] as int),
        folderId: doc['folder_id'] as String?,
        ocrText: doc['ocr_text'] as String?,
        thumbnailPath: doc['thumbnail_path'] as String?,
        pages: pagesByDoc[id] ?? [],
        tagIds: tagIdsByDoc[id] ?? [],
      );
    }).toList();
  }

  /// Update a document (atomic transaction including pages and tags)
  static Future<void> updateDocument(Document document) async {
    await db.transaction((txn) async {
      await txn.update(
        'documents',
        {
          'name': document.name,
          'modified_at': document.modifiedAt.millisecondsSinceEpoch,
          'folder_id': document.folderId,
          'ocr_text': document.ocrText,
          'thumbnail_path': document.thumbnailPath,
        },
        where: 'id = ?',
        whereArgs: [document.id],
      );

      // Sync pages: delete existing and re-insert
      await txn.delete('pages',
          where: 'document_id = ?', whereArgs: [document.id]);
      for (final page in document.pages) {
        await txn.insert('pages', {
          'id': page.id,
          'document_id': document.id,
          'image_path': page.imagePath,
          'processed_image_path': page.processedImagePath,
          'page_number': page.pageNumber,
          'applied_filter': page.appliedFilter.name,
          'ocr_text': page.ocrText,
        });
      }

      // Sync tags: delete existing associations and re-insert
      await txn.delete('document_tags',
          where: 'document_id = ?', whereArgs: [document.id]);
      for (final tagId in document.tagIds) {
        await txn.insert('document_tags', {
          'document_id': document.id,
          'tag_id': tagId,
        });
      }
    });
  }

  /// Delete a document and all its associated image files from disk
  static Future<void> deleteDocumentWithFiles(String id) async {
    final doc = await getDocument(id);
    if (doc != null) {
      for (final page in doc.pages) {
        try {
          final imgFile = File(page.imagePath);
          if (await imgFile.exists()) {
            await imgFile.delete();
          }
        } catch (_) {}
        if (page.processedImagePath != null) {
          try {
            final procFile = File(page.processedImagePath!);
            if (await procFile.exists()) {
              await procFile.delete();
            }
          } catch (_) {}
        }
      }
      if (doc.thumbnailPath != null) {
        try {
          final thumbFile = File(doc.thumbnailPath!);
          if (await thumbFile.exists()) {
            await thumbFile.delete();
          }
        } catch (_) {}
      }
    }
    await db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  /// Delete a document (DB rows only, no file cleanup)
  static Future<void> deleteDocument(String id) async {
    await db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  // ============ Page Operations ============

  /// Insert a page
  static Future<void> insertPage(String documentId, ScannedPage page) async {
    await db.insert('pages', {
      'id': page.id,
      'document_id': documentId,
      'image_path': page.imagePath,
      'processed_image_path': page.processedImagePath,
      'page_number': page.pageNumber,
      'applied_filter': page.appliedFilter.name,
      'ocr_text': page.ocrText,
    });
  }

  /// Get pages for a document
  static Future<List<ScannedPage>> getPagesForDocument(
      String documentId) async {
    final pages = await db.query(
      'pages',
      where: 'document_id = ?',
      whereArgs: [documentId],
      orderBy: 'page_number ASC',
    );

    return pages
        .map((p) => ScannedPage(
              id: p['id'] as String,
              imagePath: p['image_path'] as String,
              processedImagePath: p['processed_image_path'] as String?,
              pageNumber: p['page_number'] as int,
              appliedFilter: FilterType.values.firstWhere(
                (f) => f.name == p['applied_filter'],
                orElse: () => FilterType.original,
              ),
              ocrText: p['ocr_text'] as String?,
            ))
        .toList();
  }

  // ============ Folder Operations ============

  /// Insert a folder
  static Future<void> insertFolder(Folder folder) async {
    await db.insert('folders', {
      'id': folder.id,
      'name': folder.name,
      'icon_name': folder.iconName,
      'color_value': folder.colorValue,
      'created_at': folder.createdAt.millisecondsSinceEpoch,
      'is_locked': folder.isLocked ? 1 : 0,
    });
  }

  /// Get all folders with document counts
  static Future<List<Folder>> getAllFolders() async {
    final folders = await db.rawQuery('''
      SELECT f.*, COUNT(d.id) as doc_count
      FROM folders f
      LEFT JOIN documents d ON d.folder_id = f.id
      GROUP BY f.id
      ORDER BY f.name ASC
    ''');

    return folders
        .map((f) => Folder(
              id: f['id'] as String,
              name: f['name'] as String,
              iconName: f['icon_name'] as String?,
              colorValue: f['color_value'] as int,
              createdAt:
                  DateTime.fromMillisecondsSinceEpoch(f['created_at'] as int),
              documentCount: f['doc_count'] as int,
              isLocked: (f['is_locked'] as int) == 1,
            ))
        .toList();
  }

  /// Get a folder by name (case-insensitive)
  static Future<Folder?> getFolderByName(String name) async {
    final folders = await db.query(
      'folders',
      where: 'LOWER(name) = ?',
      whereArgs: [name.toLowerCase()],
    );

    if (folders.isEmpty) return null;

    final f = folders.first;
    // We need to extend this query if we want document counts, but for quick lookup this is fine
    // Or we can reuse existing logic but it's heavier.
    // Let's keep it simple for now, document count 0 is acceptable for lookup.
    
    return Folder(
      id: f['id'] as String,
      name: f['name'] as String,
      iconName: f['icon_name'] as String?,
      colorValue: f['color_value'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(f['created_at'] as int),
      documentCount: 0,
      isLocked: (f['is_locked'] as int) == 1,
    );
  }

  /// Get a folder by ID
  static Future<Folder?> getFolder(String id) async {
    final folders = await db.query(
      'folders',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (folders.isEmpty) return null;

    final f = folders.first;
    return Folder(
      id: f['id'] as String,
      name: f['name'] as String,
      iconName: f['icon_name'] as String?,
      colorValue: f['color_value'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(f['created_at'] as int),
      documentCount: 0,
      isLocked: (f['is_locked'] as int) == 1,
    );
  }

  /// Delete a folder, safely moving all its documents to root (decrypting if locked),
  /// and cleaning up the encryption key.
  static Future<void> deleteFolder(String id) async {
    final folder = await getFolder(id);
    final isLocked = folder?.isLocked ?? false;

    // Fetch all documents in this folder before deleting
    final docsInFolder = await getDocumentsInFolder(id);

    // If locked, decrypt all document images on disk
    if (isLocked) {
      for (final doc in docsInFolder) {
        for (final page in doc.pages) {
          try {
            if (await EncryptionService.isFileEncrypted(page.imagePath)) {
              await EncryptionService.decryptFile(page.imagePath, id);
            }
          } catch (e) {
            debugPrint('Failed to decrypt page image on folder delete: $e');
          }
          if (page.processedImagePath != null) {
            try {
              if (await EncryptionService.isFileEncrypted(page.processedImagePath!)) {
                await EncryptionService.decryptFile(page.processedImagePath!, id);
              }
            } catch (e) {
              debugPrint('Failed to decrypt processed image on folder delete: $e');
            }
          }
        }
        if (doc.thumbnailPath != null) {
          try {
            if (await EncryptionService.isFileEncrypted(doc.thumbnailPath!)) {
              await EncryptionService.decryptFile(doc.thumbnailPath!, id);
            }
          } catch (e) {
            debugPrint('Failed to decrypt thumbnail on folder delete: $e');
          }
        }
      }
      // Purge key from FlutterSecureStorage
      try {
        await EncryptionService.deleteKeyForFolder(id);
      } catch (e) {
        debugPrint('Failed to delete key for folder: $e');
      }
    }

    await db.transaction((txn) async {
      // Move documents inside this folder to root
      await txn.update(
        'documents',
        {'folder_id': null},
        where: 'folder_id = ?',
        whereArgs: [id],
      );
      // Delete the folder
      await txn.delete('folders', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Update a folder
  static Future<void> updateFolder(Folder folder) async {
    await db.update(
      'folders',
      {
        'name': folder.name,
        'icon_name': folder.iconName,
        'color_value': folder.colorValue,
        'is_locked': folder.isLocked ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [folder.id],
    );
  }

  // ============ Tag Operations ============

  /// Insert a tag
  static Future<void> insertTag(Tag tag) async {
    await db.insert('tags', {
      'id': tag.id,
      'name': tag.name,
      'color_value': tag.colorValue,
    });
  }

  /// Get all tags
  static Future<List<Tag>> getAllTags() async {
    final tags = await db.query('tags', orderBy: 'name ASC');
    return tags
        .map((t) => Tag(
              id: t['id'] as String,
              name: t['name'] as String,
              colorValue: t['color_value'] as int,
            ))
        .toList();
  }

  /// Get tag IDs for a document
  static Future<List<String>> getTagIdsForDocument(String documentId) async {
    final result = await db.query(
      'document_tags',
      columns: ['tag_id'],
      where: 'document_id = ?',
      whereArgs: [documentId],
    );
    return result.map((r) => r['tag_id'] as String).toList();
  }

  /// Delete a tag
  static Future<void> deleteTag(String id) async {
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }
}
