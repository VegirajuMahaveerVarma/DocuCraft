import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class LocalDocument {
  const LocalDocument({
    required this.id,
    required this.name,
    required this.path,
    required this.extension,
    required this.sizeBytes,
    required this.importedAt,
    this.isFavorite = false,
    this.folder = 'Unfiled',
    this.isTrashed = false,
  });

  final String id;
  final String name;
  final String path;
  final String extension;
  final int sizeBytes;
  final DateTime importedAt;
  final bool isFavorite;
  final String folder;
  final bool isTrashed;

  factory LocalDocument.fromJson(Map<String, dynamic> json) {
    return LocalDocument(
      id: json['id'] as String,
      name: json['name'] as String,
      path: json['path'] as String,
      extension: json['extension'] as String,
      sizeBytes: json['sizeBytes'] as int,
      importedAt: DateTime.parse(json['importedAt'] as String),
      isFavorite: json['isFavorite'] as bool? ?? false,
      folder: json['folder'] as String? ?? 'Unfiled',
      isTrashed: json['isTrashed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'extension': extension,
        'sizeBytes': sizeBytes,
        'importedAt': importedAt.toIso8601String(),
        'isFavorite': isFavorite,
        'folder': folder,
        'isTrashed': isTrashed,
      };
}

class LocalDocumentStore {
  static const _indexName = 'documents.json';
  static const _activityName = 'activity.json';
  static const _folderName = 'documents';

  Future<Directory> _documentsDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/$_folderName');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> _indexFile() async {
    final directory = await _documentsDirectory();
    return File('${directory.path}/$_indexName');
  }

  Future<List<LocalDocument>> loadDocuments() async {
    final index = await _indexFile();
    if (!await index.exists()) return [];
    try {
      final decoded = jsonDecode(await index.readAsString()) as List<dynamic>;
      final documents = decoded
          .map((item) => LocalDocument.fromJson(item as Map<String, dynamic>))
          .where((document) => File(document.path).existsSync())
          .toList();
      documents.sort((a, b) => b.importedAt.compareTo(a.importedAt));
      return documents;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<List<LocalDocument>> importFiles() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'doc', 'docx', 'txt'],
    );
    if (result.isEmpty) return loadDocuments();

    // Read and validate the complete selection before writing anything. This
    // prevents a bad/empty file late in a multi-file selection from leaving
    // unindexed copies behind.
    final selected = <({PlatformFile file, List<int> bytes, String safeName, String extension})>[];
    for (final file in result.files) {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw FileSystemException('The selected file is empty.', file.name);
      }
      final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final extension = safeName.contains('.')
          ? safeName.split('.').last.toLowerCase()
          : '';
      selected.add((
        file: file,
        bytes: bytes,
        safeName: safeName,
        extension: extension,
      ));
    }

    final directory = await _documentsDirectory();
    final documents = await loadDocuments();
    final now = DateTime.now();
    final createdFiles = <File>[];
    try {
      for (var index = 0; index < selected.length; index++) {
        final item = selected[index];
        final id = '${now.microsecondsSinceEpoch}_${index}_${DateTime.now().microsecondsSinceEpoch}';
        final destination = File('${directory.path}/${id}_${item.safeName}');
        await destination.writeAsBytes(item.bytes, flush: true);
        createdFiles.add(destination);
        documents.insert(
          0,
          LocalDocument(
            id: id,
            name: item.file.name,
            path: destination.path,
            extension: item.extension,
            sizeBytes: item.bytes.length,
            importedAt: now,
          ),
        );
      }
      await _saveIndex(documents);
    } catch (_) {
      // Roll back files created by this import if a later write or index save
      // fails. Existing library entries are left untouched.
      for (final file in createdFiles) {
        if (await file.exists()) await file.delete();
      }
      rethrow;
    }

    await _recordActivity('Imported files', '${selected.length} file(s) added to your library.');
    return documents;
  }

  Future<LocalDocument> saveGeneratedFile(
    List<int> bytes,
    String fileName, {
    required String extension,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'File data cannot be empty.');
    }
    final directory = await _documentsDirectory();
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final normalizedExtension = extension.toLowerCase().replaceAll('.', '');
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final name = safeName.toLowerCase().endsWith('.$normalizedExtension')
        ? safeName
        : '$safeName.$normalizedExtension';
    final destination = File('${directory.path}/${id}_$name');
    await destination.writeAsBytes(bytes, flush: true);
    final document = LocalDocument(
      id: id,
      name: name,
      path: destination.path,
      extension: normalizedExtension,
      sizeBytes: bytes.length,
      importedAt: now,
    );
    final documents = await loadDocuments();
    documents.insert(0, document);
    await _saveIndex(documents);
    await _recordActivity('Created file', name);
    return document;
  }

  Future<LocalDocument> saveGeneratedPdf(List<int> bytes, String fileName) async {
    if (bytes.isEmpty) {
      throw ArgumentError.value(bytes, 'bytes', 'PDF data cannot be empty.');
    }
    final directory = await _documentsDirectory();
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final destination = File('${directory.path}/${id}_${safeName.endsWith('.pdf') ? safeName : '$safeName.pdf'}');
    await destination.writeAsBytes(bytes, flush: true);
    final document = LocalDocument(
      id: id,
      name: safeName.endsWith('.pdf') ? safeName : '$safeName.pdf',
      path: destination.path,
      extension: 'pdf',
      sizeBytes: bytes.length,
      importedAt: now,
    );
    final documents = await loadDocuments();
    documents.insert(0, document);
    await _saveIndex(documents);
    await _recordActivity('Created PDF', document.name);
    return document;
  }

  Future<List<LocalDocument>> renameDocument(
    LocalDocument document,
    String newName,
  ) async {
    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(newName, 'newName', 'Name cannot be empty.');
    }
    if (trimmedName.contains('/') || trimmedName.contains(String.fromCharCode(92))) {
      throw ArgumentError.value(newName, 'newName', 'Name cannot contain path separators.');
    }

    final extensionSuffix = document.extension.isEmpty
        ? ''
        : '.${document.extension}';
    final baseName = trimmedName.toLowerCase().endsWith(extensionSuffix)
        ? trimmedName
        : '$trimmedName$extensionSuffix';
    final safeName = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final source = File(document.path);
    final target = File('${source.parent.path}/${document.id}_$safeName');
    if (await target.exists()) {
      throw FileSystemException('A file with that name already exists.');
    }
    final documents = await loadDocuments();
    await source.rename(target.path);
    final updated = documents
        .map((item) => item.id == document.id
            ? LocalDocument(
                id: item.id,
                name: baseName,
                path: target.path,
                extension: item.extension,
                sizeBytes: item.sizeBytes,
                importedAt: item.importedAt,
                isFavorite: item.isFavorite,
                folder: item.folder,
                isTrashed: item.isTrashed,
              )
            : item)
        .toList();
    await _saveIndex(updated);
    await _recordActivity('Renamed document', '${document.name} → $baseName');
    return updated;
  }

  Future<List<LocalDocument>> deleteDocument(LocalDocument document) async {
    final documents = await loadDocuments();
    final updated = documents.map((item) {
      if (item.id != document.id) return item;
      return LocalDocument(
        id: item.id,
        name: item.name,
        path: item.path,
        extension: item.extension,
        sizeBytes: item.sizeBytes,
        importedAt: item.importedAt,
        isFavorite: item.isFavorite,
        folder: item.folder,
        isTrashed: true,
      );
    }).toList();
    await _saveIndex(updated);
    await _recordActivity('Moved to trash', document.name);
    return updated;
  }

  Future<List<LocalDocument>> restoreDocument(LocalDocument document) async {
    final documents = await loadDocuments();
    final updated = documents.map((item) {
      if (item.id != document.id) return item;
      return LocalDocument(
        id: item.id,
        name: item.name,
        path: item.path,
        extension: item.extension,
        sizeBytes: item.sizeBytes,
        importedAt: item.importedAt,
        isFavorite: item.isFavorite,
        folder: item.folder,
        isTrashed: false,
      );
    }).toList();
    await _saveIndex(updated);
    await _recordActivity('Restored document', document.name);
    return updated;
  }

  Future<List<LocalDocument>> permanentlyDeleteDocument(
    LocalDocument document,
  ) async {
    final file = File(document.path);
    if (await file.exists()) await file.delete();
    final documents = await loadDocuments();
    final updated = documents.where((item) => item.id != document.id).toList();
    await _saveIndex(updated);
    await _recordActivity('Permanently deleted', document.name);
    return updated;
  }

  Future<List<LocalDocument>> emptyTrash() async {
    final documents = await loadDocuments();
    final trashed = documents.where((item) => item.isTrashed).toList();
    for (final item in trashed) {
      final file = File(item.path);
      if (await file.exists()) await file.delete();
    }
    final updated = documents.where((item) => !item.isTrashed).toList();
    await _saveIndex(updated);
    await _recordActivity('Emptied trash', '${trashed.length} file(s) permanently deleted.');
    return updated;
  }


  Future<List<LocalDocument>> toggleFavorite(LocalDocument document) async {
    final documents = await loadDocuments();
    final updated = documents.map((item) {
      if (item.id != document.id) return item;
      return LocalDocument(
        id: item.id,
        name: item.name,
        path: item.path,
        extension: item.extension,
        sizeBytes: item.sizeBytes,
        importedAt: item.importedAt,
        isFavorite: !item.isFavorite,
        folder: item.folder,
        isTrashed: item.isTrashed,
      );
    }).toList();
    await _saveIndex(updated);
    await _recordActivity('Updated favorite', document.name);
    return updated;
  }

  Future<List<LocalDocument>> moveToFolder(
    LocalDocument document,
    String folder,
  ) async {
    final normalized = folder.trim().isEmpty ? 'Unfiled' : folder.trim();
    final documents = await loadDocuments();
    final updated = documents.map((item) {
      if (item.id != document.id) return item;
      return LocalDocument(
        id: item.id,
        name: item.name,
        path: item.path,
        extension: item.extension,
        sizeBytes: item.sizeBytes,
        importedAt: item.importedAt,
        isFavorite: item.isFavorite,
        folder: normalized,
        isTrashed: item.isTrashed,
      );
    }).toList();
    await _saveIndex(updated);
    await _recordActivity('Moved document', '${document.name} → $normalized');
    return updated;
  }

  Future<List<String>> loadFolders() async {
    final documents = await loadDocuments();
    return documents
        .where((item) => !item.isTrashed)
        .map((item) => item.folder)
        .toSet()
        .toList()
      ..sort();
  }


  Future<List<Map<String, dynamic>>> loadActivity() async {
    final directory = await _documentsDirectory();
    final file = File('${directory.path}/$_activityName');
    if (!await file.exists()) return [];
    try {
      final decoded = jsonDecode(await file.readAsString()) as List<dynamic>;
      return decoded.cast<Map<String, dynamic>>();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> _recordActivity(String action, String detail) async {
    final directory = await _documentsDirectory();
    final file = File('${directory.path}/$_activityName');
    final entries = await loadActivity();
    entries.insert(0, {
      'action': action,
      'detail': detail,
      'timestamp': DateTime.now().toIso8601String(),
    });
    if (entries.length > 100) entries.removeRange(100, entries.length);
    await file.writeAsString(jsonEncode(entries), flush: true);
  }

  Future<void> _saveIndex(List<LocalDocument> documents) async {
    final index = await _indexFile();
    await index.writeAsString(
      jsonEncode(documents.map((document) => document.toJson()).toList()),
      flush: true,
    );
  }
}
