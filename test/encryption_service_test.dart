import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:scanvault/services/encryption_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Set mock secure storage for testing
  FlutterSecureStorage.setMockInitialValues({});

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('enc_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('generateKeyForFolder and getKeyForFolder work correctly', () async {
    const folderId = 'test_folder_1';
    final key = await EncryptionService.generateKeyForFolder(folderId);
    expect(key, isNotEmpty);

    final retrieved = await EncryptionService.getKeyForFolder(folderId);
    expect(retrieved, equals(key));

    await EncryptionService.deleteKeyForFolder(folderId);
    final afterDelete = await EncryptionService.getKeyForFolder(folderId);
    expect(afterDelete, isNull);
  });

  test('encryptFile and decryptBytes work in-memory without altering disk', () async {
    const folderId = 'test_folder_2';
    await EncryptionService.generateKeyForFolder(folderId);

    // Create a dummy image file
    final sampleFile = File('${tempDir.path}/test_image.jpg');
    final originalBytes = Uint8List.fromList(List.generate(100, (i) => (i * 7) % 256));
    await sampleFile.writeAsBytes(originalBytes);

    expect(await EncryptionService.isFileEncrypted(sampleFile.path), isFalse);

    // Encrypt file on disk
    await EncryptionService.encryptFile(sampleFile.path, folderId);
    expect(await EncryptionService.isFileEncrypted(sampleFile.path), isTrue);

    // In-memory decryption via loadImageBytes
    final decryptedBytes = await EncryptionService.loadImageBytes(sampleFile.path, folderId: folderId);
    expect(decryptedBytes, equals(originalBytes));

    // Disk file must still remain encrypted
    expect(await EncryptionService.isFileEncrypted(sampleFile.path), isTrue);

    // Cleanup key
    await EncryptionService.deleteKeyForFolder(folderId);
  });

  test('migrateDocumentFiles decrypts when moving from locked to unlocked', () async {
    const folderId = 'test_folder_3';
    await EncryptionService.generateKeyForFolder(folderId);

    final sampleFile = File('${tempDir.path}/migrated.jpg');
    final originalBytes = Uint8List.fromList(List.generate(50, (i) => i));
    await sampleFile.writeAsBytes(originalBytes);

    // Start encrypted in folder 3
    await EncryptionService.encryptFile(sampleFile.path, folderId);
    expect(await EncryptionService.isFileEncrypted(sampleFile.path), isTrue);

    // Migrate to root (targetFolderIsLocked = false)
    await EncryptionService.migrateDocumentFiles(
      filePaths: [sampleFile.path],
      sourceFolderId: folderId,
      sourceFolderIsLocked: true,
      targetFolderId: null,
      targetFolderIsLocked: false,
    );

    // File on disk must now be decrypted
    expect(await EncryptionService.isFileEncrypted(sampleFile.path), isFalse);
    final onDisk = await sampleFile.readAsBytes();
    expect(onDisk, equals(originalBytes));

    await EncryptionService.deleteKeyForFolder(folderId);
  });
}
