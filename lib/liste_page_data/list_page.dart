// lib/pages/tpc_list_page.dart
import 'dart:io';
import 'package:TexPosControl/widgets/app_bars.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../security/tpc_file_service.dart';
import 'package:TexPosControl/l10n/app_localizations.dart';

/// Page d'affichage et de gestion des fichiers TPC
class TPCListPage extends StatefulWidget {
  final ValueChanged<TPCFile>? onReuse;
  const TPCListPage({super.key, this.onReuse});

  @override
  State<TPCListPage> createState() => _TPCListPageState();
}

class _TPCListPageState extends State<TPCListPage> {
  final TPCFileService _fileService = TPCFileService();
  List<TPCFile> _files = []; // Liste complète des fichiers
  List<TPCFile> _filteredFiles = []; // Liste filtrée pour l'affichage
  bool _isLoading = true; // État de chargement
  String _searchQuery = ''; // Texte de recherche

  @override
  void initState() {
    super.initState();
    _loadFiles(); // Charge les fichiers au démarrage
  }

  /// Charge la liste des fichiers TPC depuis le service
  Future<void> _loadFiles() async {
    setState(() => _isLoading = true);
    try {
      final files = await _fileService.getTPCFiles();
      setState(() {
        _files = files;
        _filteredFiles = files;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage('Erreur de chargement: $e');
    }
  }

  /// Filtre les fichiers selon la requête de recherche
  void _filterFiles(String query) {
    setState(() {
      _searchQuery = query;
      _filteredFiles = _fileService.filterTPCFiles(_files, query);
    });
  }

  /// Importe un fichier TPC depuis le système de fichiers
  Future<void> _importFile() async {
    try {
      // Sélectionne un fichier .tpc
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['tpc'],
        dialogTitle: 'Sélectionner un fichier TPC',
      );

      if (result == null || result.files.single.path == null) return;

      final path = result.files.single.path!;
      final fileName = result.files.single.name;

      // Vérifie si le fichier existe déjà
      if (_files.any((f) => f.fileName == fileName)) {
        final confirm = await _confirmDialog(
          'Fichier existant',
          'Un fichier "$fileName" existe déjà. Voulez-vous le remplacer ?',
        );
        if (confirm != true) return;
      }

      // Extrait et copie le fichier
      final tpcFile = await _fileService.extractTPCFile(path);
      if (tpcFile == null) {
        _showMessage('Fichier invalide ou corrompu');
        return;
      }

      final dir = await _fileService.getTPCDirectory();
      final newPath = '${dir.path}/$fileName';
      await File(path).copy(newPath);

      // Ajoute le fichier à la liste
      setState(() {
        _files.add(
          TPCFile(
            fileName: fileName,
            path: newPath,
            lastModified: DateTime.now(),
            data: tpcFile.data,
            isEncrypted: tpcFile.isEncrypted,
          ),
        );
        _filterFiles(_searchQuery);
      });

      _showMessage('Fichier importé avec succès');
    } catch (e) {
      _showMessage('Erreur d\'import: $e');
    }
  }

  /// Supprime un fichier TPC
  Future<void> _deleteFile(TPCFile file) async {
    final confirm = await _confirmDialog(
      'Supprimer le fichier',
      'Voulez-vous vraiment supprimer "${file.fileName}" ?',
      isDelete: true,
    );

    if (confirm != true) return;

    final success = await _fileService.deleteTPCFile(file.path);
    if (success) {
      setState(() {
        _files.remove(file);
        _filterFiles(_searchQuery);
      });
      _showMessage('Fichier supprimé');
    }
  }

  /// Affiche une boîte de dialogue de confirmation
  Future<bool?> _confirmDialog(
    String title,
    String content, {
    bool isDelete = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: isDelete
                ? TextButton.styleFrom(foregroundColor: Colors.red)
                : null,
            child: Text(isDelete ? 'Supprimer' : 'Remplacer'),
          ),
        ],
      ),
    );
  }

  /// Affiche un message en bas de l'écran
  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Gère la réutilisation d'un fichier TPC
  void _reuseTPCFile(TPCFile file) {
    if (widget.onReuse != null) {
      widget.onReuse!(file);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBars.listePage(context,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),color: Color(0xffffffff),
          onPressed: _loadFiles,
        ),

        IconButton(
          icon: const Icon(Icons.import_contacts),color: Color(0xffffffff),
          onPressed: _importFile,
          ),

      ]),

      body: Column(
        children: [
          _buildSearchBar(t),
          _buildFileCounter(t),
          Expanded(child: _buildFileList(t)),
        ],
      ),
    );
  }

  /// Construit le compteur de fichiers
  Widget _buildFileCounter(AppLocalizations t) {
    final count = _filteredFiles.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          '$count fichier${count > 1 ? 's' : ''}',
          style: TextStyle(color: Colors.grey[600]),
        ),
      ),
    );
  }

  /// Construit la barre de recherche
  Widget _buildSearchBar(AppLocalizations t) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        decoration: InputDecoration(
          hintText: t.searchFile,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => _filterFiles(''),
                )
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onChanged: _filterFiles,
      ),
    );
  }

  /// Construit la liste des fichiers
  Widget _buildFileList(AppLocalizations t) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_filteredFiles.isEmpty) {
      return _buildEmptyState(t);
    }

    return ListView.builder(
      itemCount: _filteredFiles.length,
      itemBuilder: (context, index) {
        final file = _filteredFiles[index];
        return _TPCFileCard(
          file: file,
          onDelete: () => _deleteFile(file),
          onReuse: (selectedFile) => _reuseTPCFile(selectedFile),
        );
      },
    );
  }

  /// Construit l'état vide (aucun fichier)
  Widget _buildEmptyState(AppLocalizations t) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty
                ? t.noFilesFound
                : '${t.noFilesFound} "$_searchQuery"',
            style: TextStyle(color: Colors.grey[600], fontSize: 16),
          ),
        ],
      ),
    );
  }
}

/// Widget d'affichage d'une carte de fichier TPC
class _TPCFileCard extends StatelessWidget {
  final TPCFile file;
  final VoidCallback onDelete;
  final Function(TPCFile file) onReuse;

  const _TPCFileCard({
    required this.file,
    required this.onDelete,
    required this.onReuse,
  });

  /// Affiche le menu d'options
  void _showOptionsMenu(BuildContext parentContext) {
    final t = AppLocalizations.of(parentContext)!;

    showDialog(
      context: parentContext,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          constraints: const BoxConstraints(
            maxWidth: 300,
            maxHeight: 200,
            minWidth: 280,
            minHeight: 150,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _showDetails(parentContext);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    alignment: Alignment.centerLeft,
                  ),
                  child: Text(
                    t.fileLocation,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    onReuse(file);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    alignment: Alignment.centerLeft,
                  ),
                  child: Text(t.reuse, style: const TextStyle(fontSize: 20)),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    onDelete();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    alignment: Alignment.centerLeft,
                  ),
                  child: Text(
                    t.delete,
                    style: const TextStyle(fontSize: 20, color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        leading: Icon(
          file.isEncrypted ? Icons.lock_open : Icons.lock_open,
          color: file.isEncrypted ? Colors.green : Colors.green,
        ),
        title: Text(
          file.fileName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Modifié: ${_formatDate(file.lastModified)}',
          style: TextStyle(color: Colors.grey[600]),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _showOptionsMenu(context),
              icon: const Icon(Icons.more_vert, color: Colors.black),
              tooltip: 'Options',
            ),
          ],
        ),
        children: [_buildFileData()],
      ),
    );
  }

  /// Construit l'affichage des données du fichier
  Widget _buildFileData() {
    final displayKeys = TPCFileService.getDisplayKeys();
    final dataEntries = displayKeys.where((key) => file.data.containsKey(key));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Données du fichier',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Divider(),
          ...dataEntries.map((key) => _buildDataRow(key)),
          const SizedBox(height: 8),
          _buildPathInfo(),
        ],
      ),
    );
  }

  /// Construit une ligne de données clé/valeur
  Widget _buildDataRow(String key) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '${TPCFileService.getDisplayName(key)}:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              file.data[key] ?? '-',
              style: const TextStyle(fontWeight: FontWeight.w300),
            ),
          ),
        ],
      ),
    );
  }

  /// Construit l'affichage du chemin du fichier
  Widget _buildPathInfo() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Icon(Icons.folder, size: 16, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              file.path,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Formate la date en texte lisible
  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 0)
      return 'Il y a ${diff.inDays} jour${diff.inDays > 1 ? 's' : ''}';
    if (diff.inHours > 0)
      return 'Il y a ${diff.inHours} heure${diff.inHours > 1 ? 's' : ''}';
    if (diff.inMinutes > 0)
      return 'Il y a ${diff.inMinutes} minute${diff.inMinutes > 1 ? 's' : ''}';
    return 'À l\'instant';
  }

  /// Affiche les détails du fichier dans une boîte de dialogue
  void _showDetails(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final displayKeys = TPCFileService.getDisplayKeys();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.fileDetails),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${t.appTitle}: ${file.fileName}'),
              Text('${t.fileLocation}: ${file.path}'),
              Text('${t.update}: ${file.lastModified.toLocal()}'),
              const Divider(),
              const Text(
                'Data:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...displayKeys
                  .where((key) => file.data.containsKey(key))
                  .map(
                    (key) => Text(
                      '${TPCFileService.getDisplayName(key)}: ${file.data[key] ?? '-'}',
                    ),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.close),
          ),
        ],
      ),
    );
  }
}
