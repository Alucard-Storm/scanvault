import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scanvault/app.dart';
import 'package:scanvault/models/document.dart';
import 'package:scanvault/models/folder.dart';
import 'package:scanvault/models/tag.dart';
import 'package:scanvault/providers/document_provider.dart';
import 'package:scanvault/services/storage_service.dart';

class FakeDocumentsNotifier extends StateNotifier<AsyncValue<List<Document>>>
    implements DocumentsNotifier {
  FakeDocumentsNotifier([List<Document> docs = const []])
      : super(AsyncValue.data(docs));

  @override
  Future<void> loadDocuments() async {}

  @override
  Future<void> addDocument(Document document) async {}

  @override
  Future<void> updateDocument(Document document) async {}

  @override
  Future<void> deleteDocument(String id) async {}

  @override
  Document? getDocumentById(String id) => null;
}

class FakeFoldersNotifier extends StateNotifier<AsyncValue<List<Folder>>>
    implements FoldersNotifier {
  FakeFoldersNotifier([List<Folder> folders = const []])
      : super(AsyncValue.data(folders));

  @override
  Future<void> loadFolders() async {}

  @override
  Future<void> addFolder(Folder folder) async {}

  @override
  Future<void> updateFolder(Folder folder) async {}

  @override
  Future<void> deleteFolder(String id) async {}
}

class FakeTagsNotifier extends StateNotifier<AsyncValue<List<Tag>>>
    implements TagsNotifier {
  FakeTagsNotifier([List<Tag> tags = const []]) : super(AsyncValue.data(tags));

  @override
  Future<void> loadTags() async {}

  @override
  Future<void> addTag(Tag tag) async {}

  @override
  Future<void> deleteTag(String id) async {}
}

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storageService = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storageService),
          documentsProvider.overrideWith((ref) => FakeDocumentsNotifier()),
          foldersProvider.overrideWith((ref) => FakeFoldersNotifier()),
          tagsProvider.overrideWith((ref) => FakeTagsNotifier()),
        ],
        child: const ScanVaultApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify that the app starts with ScanVault title
    expect(find.text('ScanVault'), findsOneWidget);
  });
}
