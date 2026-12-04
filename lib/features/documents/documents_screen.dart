import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/app_colors.dart';
import 'data/local_document_store.dart';
import 'presentation/pdf_viewer_screen.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _store = LocalDocumentStore();
  final _searchController = TextEditingController();
  List<LocalDocument> _documents = [];
  List<String> _folders = ['Unfiled'];
  String _folder = 'All folders';
  String _filter = 'All files';
  String _sort = 'Newest';
  bool _loading = true;
  bool _importing = false;
  bool _showTrash = false;
  final Set<String> _selectedIds = <String>{};
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDocuments() async {
    try {
      final documents = await _store.loadDocuments();
      final folders = await _store.loadFolders();
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _folders = folders;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your local document library.';
      });
    }
  }

  Future<void> _openDocument(LocalDocument document) async {
    if (document.extension == 'pdf') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PdfViewerScreen(
            path: document.path,
            title: document.name,
          ),
        ),
      );
      return;
    }
    try {
      final result = await OpenFilex.open(document.path);
      if (!mounted || result.type == ResultType.done) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open file: ${result.message}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No compatible app could open this file.')),
      );
    }
  }

  Future<void> _shareDocument(LocalDocument document) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(document.path, name: document.name)],
          subject: document.name,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share document: $error')),
      );
    }
  }

  Future<void> _renameDocument(LocalDocument document) async {
    final controller = TextEditingController(text: document.name);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename document'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty || !mounted) return;
    try {
      final docs = await _store.renameDocument(document, value);
      if (mounted) setState(() => _documents = docs);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Rename failed: $error')));
    }
  }

  Future<void> _deleteDocument(LocalDocument document) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move to trash?'),
        content: const Text('You can restore this file from Trash later. It will not be permanently deleted yet.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Move to trash')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final docs = await _store.deleteDocument(document);
      if (mounted) setState(() => _documents = docs);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $error')));
    }
  }


  Future<void> _toggleFavorite(LocalDocument document) async {
    final docs = await _store.toggleFavorite(document);
    if (mounted) setState(() => _documents = docs);
  }

  Future<void> _moveToFolder(LocalDocument document) async {
    final controller = TextEditingController(text: document.folder);
    final folder = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move to folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Folder name',
            hintText: 'Work, Study, Personal…',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Move')),
        ],
      ),
    );
    controller.dispose();
    if (folder == null || folder.isEmpty) return;
    final docs = await _store.moveToFolder(document, folder);
    final folders = await _store.loadFolders();
    if (mounted) {
      setState(() {
        _documents = docs;
        _folders = folders;
      });
    }
  }

  Future<void> _importDocuments() async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final documents = await _store.importFiles();
      final folders = await _store.loadFolders();
      if (!mounted) return;
      setState(() { _documents = documents; _folders = folders; });
      if (documents.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Files added to your DocuCraft library.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Import failed. Please try selecting the files again.');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  List<LocalDocument> get _visibleDocuments {
    final query = _searchController.text.trim().toLowerCase();
    return _documents.where((document) {
      final searchableText = '${document.name} ${document.extension} ${document.folder}'.toLowerCase();
      final matchesQuery = query.isEmpty || searchableText.contains(query);
      if (document.isTrashed != _showTrash) return false;
      final matchesFilter = switch (_filter) {
        'PDFs' => document.extension == 'pdf',
        'Images' => ['jpg', 'jpeg', 'png', 'webp'].contains(document.extension),
        'Favorites' => document.isFavorite,
        _ => true,
      };
      final matchesFolder = _folder == 'All folders' || document.folder == _folder;
      return matchesQuery && (_showTrash || (matchesFilter && matchesFolder));
    }).toList()
      ..sort((a, b) {
        if (_sort == 'Name') {
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }
        if (_sort == 'Largest') {
          return b.sizeBytes.compareTo(a.sizeBytes);
        }
        return b.importedAt.compareTo(a.importedAt);
      });
  }

  void _toggleSelection(LocalDocument document) {
    setState(() {
      if (!_selectedIds.add(document.id)) _selectedIds.remove(document.id);
    });
  }

  void _clearSelection() => setState(_selectedIds.clear);

  List<LocalDocument> get _selectedDocuments =>
      _documents.where((item) => _selectedIds.contains(item.id)).toList();

  Future<void> _shareSelected() async {
    final selected = _selectedDocuments;
    if (selected.isEmpty) return;
    try {
      await SharePlus.instance.share(
        ShareParams(files: selected.map((item) => XFile(item.path, name: item.name)).toList()),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share selected files: $error')),
        );
      }
    }
  }

  Future<void> _favoriteSelected() async {
    final selected = _selectedDocuments;
    try {
      var documents = _documents;
      for (final item in selected.where((item) => !item.isFavorite)) {
        documents = await _store.toggleFavorite(item);
      }
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _selectedIds.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ${selected.length} selected file(s) to favorites.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update favorites: $error')),
        );
      }
    }
  }

  Future<void> _moveSelected() async {
    final selected = _selectedDocuments;
    final controller = TextEditingController(text: 'Unfiled');
    final folder = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move selected files'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Folder name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Move')),
        ],
      ),
    );
    controller.dispose();
    if (folder == null || folder.trim().isEmpty) return;
    try {
      var documents = _documents;
      for (final item in selected) {
        documents = await _store.moveToFolder(item, folder);
      }
      final folders = await _store.loadFolders();
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _folders = folders;
        _selectedIds.clear();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not move selected files: $error')),
        );
      }
    }
  }

  Future<void> _deleteSelected() async {
    final selected = _selectedDocuments;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete selected files?'),
        content: Text('Move ${selected.length} selected file(s) to Trash? You can restore them later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Move to trash')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      var documents = _documents;
      for (final item in selected) {
        documents = await _store.deleteDocument(item);
      }
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _selectedIds.clear();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete selected files: $error')),
        );
      }
    }
  }

  Future<void> _restoreDocument(LocalDocument document) async {
    try {
      final docs = await _store.restoreDocument(document);
      if (!mounted) return;
      setState(() => _documents = docs);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${document.name} restored.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not restore file: $error')),
        );
      }
    }
  }

  Future<void> _permanentlyDeleteDocument(LocalDocument document) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Permanently delete?'),
        content: Text('${document.name} will be removed from DocuCraft storage and cannot be restored.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final docs = await _store.permanentlyDeleteDocument(document);
      if (!mounted) return;
      setState(() => _documents = docs);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not permanently delete file: $error')),
        );
      }
    }
  }

  Future<void> _emptyTrash() async {
    final count = _documents.where((item) => item.isTrashed).length;
    if (count == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Empty Trash?'),
        content: Text('Permanently delete all $count file(s) in Trash? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Empty Trash'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final docs = await _store.emptyTrash();
      if (!mounted) return;
      setState(() {
        _documents = docs;
        _selectedIds.clear();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not empty Trash: $error')),
        );
      }
    }
  }

  Future<void> _restoreSelected() async {
    final selected = _selectedDocuments;
    try {
      var documents = _documents;
      for (final item in selected) {
        documents = await _store.restoreDocument(item);
      }
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _selectedIds.clear();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not restore selected files: $error')),
        );
      }
    }
  }

  Future<void> _permanentlyDeleteSelected() async {
    final selected = _selectedDocuments;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Permanently delete selected files?'),
        content: Text('Delete ${selected.length} file(s) forever? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete permanently')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      var documents = _documents;
      for (final item in selected) {
        documents = await _store.permanentlyDeleteDocument(item);
      }
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _selectedIds.clear();
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not permanently delete selected files: $error')),
        );
      }
    }
  }

  void _showDetails(LocalDocument document) {
    final size = document.sizeBytes < 1024 * 1024
        ? (document.sizeBytes / 1024).toStringAsFixed(1) + ' KB'
        : (document.sizeBytes / (1024 * 1024)).toStringAsFixed(2) + ' MB';
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('File details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ' + document.name),
            Text('Type: ' + document.extension.toUpperCase()),
            Text('Size: ' + size),
            Text('Added: ' + document.importedAt.toLocal().toString()),
            const Text('Storage: DocuCraft private storage'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleDocuments = _visibleDocuments;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedIds.isEmpty ? (_showTrash ? 'Trash' : 'Documents') : '${_selectedIds.length} selected',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                  ),
                ),
                if (_selectedIds.isNotEmpty) ...[
                  IconButton(tooltip: 'Select all visible', onPressed: () => setState(() => _selectedIds.addAll(visibleDocuments.map((item) => item.id))), icon: const Icon(Icons.select_all_rounded)),
                  IconButton(tooltip: 'Share selected', onPressed: _shareSelected, icon: const Icon(Icons.share_rounded)),
                  PopupMenuButton<String>(
                    tooltip: 'Selected file actions',
                    onSelected: (action) {
                      if (action == 'favorite') _favoriteSelected();
                      if (action == 'folder') _moveSelected();
                      if (action == 'delete') _deleteSelected();
                      if (action == 'restore') _restoreSelected();
                      if (action == 'permanent') _permanentlyDeleteSelected();
                    },
                    itemBuilder: (context) => _showTrash
                        ? const [
                            PopupMenuItem(value: 'restore', child: Text('Restore selected')),
                            PopupMenuItem(value: 'permanent', child: Text('Delete permanently')),
                          ]
                        : const [
                            PopupMenuItem(value: 'favorite', child: Text('Add to favorites')),
                            PopupMenuItem(value: 'folder', child: Text('Move to folder')),
                            PopupMenuItem(value: 'delete', child: Text('Move to Trash')),
                          ],
                  ),
                  IconButton(tooltip: 'Clear selection', onPressed: _clearSelection, icon: const Icon(Icons.close_rounded)),
                ] else ...[
                  if (_showTrash && _documents.any((item) => item.isTrashed))
                    IconButton(
                      tooltip: 'Empty Trash',
                      onPressed: _emptyTrash,
                      icon: const Icon(Icons.delete_sweep_outlined),
                    ),
                  IconButton(
                    tooltip: _showTrash ? 'Back to Documents' : 'Open Trash',
                    onPressed: () => setState(() {
                      _showTrash = !_showTrash;
                      _selectedIds.clear();
                      _searchController.clear();
                    }),
                    icon: Icon(_showTrash ? Icons.folder_outlined : Icons.delete_outline_rounded),
                  ),
                  if (!_showTrash)
                    IconButton.filledTonal(
                    tooltip: 'Import files',
                    onPressed: _importing ? null : _importDocuments,
                    icon: _importing
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.add_rounded),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _showTrash ? 'Deleted files stay here until you restore or permanently delete them.' : 'Your files, organized your way.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.mutedInk,
                  ),
            ),
            if (!_showTrash) ...[
            const SizedBox(height: 22),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search documents',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                _FilterChip(
                  label: 'All files',
                  selected: _filter == 'All files',
                  onTap: () => setState(() => _filter = 'All files'),
                ),
                _FilterChip(
                  label: 'PDFs',
                  selected: _filter == 'PDFs',
                  onTap: () => setState(() => _filter = 'PDFs'),
                ),
                _FilterChip(
                  label: 'Images',
                  selected: _filter == 'Images',
                  onTap: () => setState(() => _filter = 'Images'),
                ),
                _FilterChip(
                  label: 'Favorites',
                  selected: _filter == 'Favorites',
                  onTap: () => setState(() => _filter = 'Favorites'),
                ),
              ],
            ),
            if (_folders.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _folder,
                decoration: const InputDecoration(
                  labelText: 'Folder',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: 'All folders', child: Text('All folders')),
                  ..._folders.map((folder) => DropdownMenuItem(value: folder, child: Text(folder))),
                ],
                onChanged: (value) => setState(() => _folder = value ?? 'All folders'),
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: PopupMenuButton<String>(
                tooltip: 'Sort documents',
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'Newest', child: Text('Newest first')),
                  PopupMenuItem(value: 'Name', child: Text('Name')),
                  PopupMenuItem(value: 'Largest', child: Text('Largest first')),
                ],
                child: Chip(
                  avatar: const Icon(Icons.sort_rounded, size: 18),
                  label: Text(_sort),
                ),
              ),
            ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : visibleDocuments.isEmpty
                      ? _EmptyLibrary(
                          hasDocuments: _showTrash || _documents.isNotEmpty,
                          onImport: _importDocuments,
                        )
                      : ListView.separated(
                          itemCount: visibleDocuments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final document = visibleDocuments[index];
                            return _DocumentTile(
                              document: document,
                              selected: _selectedIds.contains(document.id),
                              onTap: () => _selectedIds.isNotEmpty ? _toggleSelection(document) : _openDocument(document),
                              onLongPress: () => _toggleSelection(document),
                              onSelect: () => _toggleSelection(document),
                              onRename: () => _renameDocument(document),
                              onDelete: () => _deleteDocument(document),
                              onShare: () => _shareDocument(document),
                              onDetails: () => _showDetails(document),
                              onFavorite: () => _toggleFavorite(document),
                              onMoveToFolder: () => _moveToFolder(document),
                              inTrash: _showTrash,
                              onRestore: () => _restoreDocument(document),
                              onPermanentDelete: () => _permanentlyDeleteDocument(document),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
        label: Text(label),
        onPressed: onTap,
        backgroundColor: selected ? AppColors.primary : Theme.of(context).colorScheme.surface,
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? Colors.white : null,
              fontWeight: FontWeight.w600,
            ),
      );
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({
    required this.hasDocuments,
    required this.onImport,
  });

  final bool hasDocuments;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 290),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.scanTint,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.folder_open_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              hasDocuments ? 'No matching documents' : 'Your library is empty',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              hasDocuments
                  ? 'Try another search or choose a different filter.'
                  : 'Import PDFs, images and other files. They are copied into DocuCraft’s private app storage.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.mutedInk,
                    height: 1.45,
                  ),
            ),
            if (!hasDocuments) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onImport,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Import files'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.document, required this.selected, required this.onTap, required this.onLongPress, required this.onSelect, required this.onRename, required this.onDelete, required this.onShare, required this.onDetails, required this.onFavorite, required this.onMoveToFolder, required this.inTrash, required this.onRestore, required this.onPermanentDelete});

  final LocalDocument document;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onSelect;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onShare;
  final VoidCallback onDetails;
  final VoidCallback onFavorite;
  final VoidCallback onMoveToFolder;
  final bool inTrash;
  final VoidCallback onRestore;
  final VoidCallback onPermanentDelete;

  @override
  Widget build(BuildContext context) {
    final isPdf = document.extension == 'pdf';
    final isImage = ['jpg', 'jpeg', 'png', 'webp'].contains(document.extension);
    final icon = isPdf
        ? Icons.picture_as_pdf_rounded
        : isImage
            ? Icons.image_rounded
            : Icons.description_rounded;
    final size = document.sizeBytes < 1024 * 1024
        ? '${(document.sizeBytes / 1024).toStringAsFixed(0)} KB'
        : '${(document.sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: selected ? 'Deselect file' : 'Select file',
                visualDensity: VisualDensity.compact,
                onPressed: onSelect,
                icon: Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.scanTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      document.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${document.extension.toUpperCase()}  •  $size  •  ${document.folder}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedInk,
                          ),
                    ),
                  ],
                ),
              ),
              if (document.isFavorite)
                const Padding(
                  padding: EdgeInsets.only(right: 2),
                  child: Icon(Icons.star_rounded, color: Color(0xFFE0A126), size: 19),
                ),
              PopupMenuButton<String>(
                tooltip: 'Document actions',
                onSelected: (action) {
                  if (action == 'rename') onRename();
                  if (action == 'delete') onDelete();
                  if (action == 'share') onShare();
                  if (action == 'details') onDetails();
                  if (action == 'favorite') onFavorite();
                  if (action == 'folder') onMoveToFolder();
                  if (action == 'restore') onRestore();
                  if (action == 'permanent') onPermanentDelete();
                },
                itemBuilder: (context) => inTrash ? [
                  const PopupMenuItem(value: 'restore', child: Text('Restore')),
                  const PopupMenuItem(value: 'permanent', child: Text('Delete permanently')),
                ] : [
                  PopupMenuItem(value: 'favorite', child: Text(document.isFavorite ? 'Remove favorite' : 'Add to favorites')),
                  const PopupMenuItem(value: 'folder', child: Text('Move to folder')),
                  const PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'share', child: Text('Share')),
                  PopupMenuItem(value: 'details', child: Text('Details')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
