// lib/services/tpc_file_service.dart
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:TexPosControl/security/encryption_service.dart';

class TPCFile {
  final String fileName;
  final String path;
  final Map<String, String> data;
  final String? filePath;
  bool isEncrypted;
  DateTime lastModified;

  TPCFile({
    required this.fileName,
    required this.path,
    required this.lastModified,
    required this.data,
    this.isEncrypted = true,
    this.filePath,
  });

  factory TPCFile.fromFile(File file, Map<String, String> data) {
    return TPCFile(
      fileName: file.path.split('/').last,
      path: file.path,
      lastModified: file.lastModifiedSync(),
      data: data,
    );
  }
}

class TPCFileService {
  static String get _password => dotenv.env['TPC_PASSWORD'] ?? '';
  static const String _tpcExtension = '.tpc';

  // Dossier de stockage des fichiers TPC
  Future<Directory> getTPCDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final tpcDir = Directory('${appDir.path}/TPCFiles');
    if (!await tpcDir.exists()) {
      await tpcDir.create(recursive: true);
    }
    return tpcDir;
  }

  // encrypt un contenu (export "Personnalisé")
  Future<String> encrytContent(String plaiContent) async {
    return await EncryptionService.encrypt(plaiContent, _password);
  }

  // décrypte un contenu
  Future<String> decryptContent(String encryptedContent) async {
    return await EncryptionService.decrypt(encryptedContent, _password);
  }

  // Récupérer tous les fichiers TPC
  Future<List<TPCFile>> getTPCFiles() async {
    final dir = await getTPCDirectory();
    final files = await dir.list().where((entity) => 
      entity is File && entity.path.endsWith(_tpcExtension)
    ).toList();

    List<TPCFile> tpcFiles = [];

    for (var entity in files) {
      try {
        final file = entity as File;
        final content = await file.readAsString();
        final decryptedContent = await EncryptionService.decrypt(content, _password);
        final data = _parseTPCContent(decryptedContent);
        
        tpcFiles.add(TPCFile.fromFile(file, data));
      } catch (e) {
        // Si le déchiffrement échoue, essayer en texte clair
        try {
          final file = entity as File;
          final content = await file.readAsString();
          final data = _parseTPCContent(content);
          tpcFiles.add(TPCFile(
            fileName: file.path.split('/').last,
            path: file.path,
            lastModified: file.lastModifiedSync(),
            data: data,
            isEncrypted: false,
          ));
        } catch (e) {
          print('Erreur lors du chargement de ${entity.path}: $e');
        }
      }
    }

    // Trier par date de modification (plus récent en premier)
    tpcFiles.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return tpcFiles;
  }

  // Extraire un fichier TPC
  Future<TPCFile?> extractTPCFile(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;

      final content = await file.readAsString();
      final decryptedContent = await EncryptionService.decrypt(content, _password);
      final data = _parseTPCContent(decryptedContent);
      
      return TPCFile.fromFile(file, data);
    } catch (e) {
      // Essayer en texte clair
      try {
        final file = File(path);
        final content = await file.readAsString();
        final data = _parseTPCContent(content);
        return TPCFile(
          fileName: file.path.split('/').last,
          path: file.path,
          lastModified: file.lastModifiedSync(),
          data: data,
          isEncrypted: false,
        );
      } catch (e) {
        return null;
      }
    }
  }

  // Enregistrer un fichier TPC
  Future<bool> saveTPCFile(Map<String, String> data, {String? customPath}) async {
    try {
      final content = _buildTPCContent(data);
      final encryptedContent = await EncryptionService.encrypt(content, _password);

      String path;
      if (customPath != null) {
        path = customPath;
      } else {
        final dir = await getTPCDirectory();
        final fileName = 'textposcontrol_${DateTime.now().millisecondsSinceEpoch}.tpc';
        path = '${dir.path}/$fileName';
      }

      final file = File(path);
      await file.writeAsString(encryptedContent);
      return true;
    } catch (e) {
      print('Erreur lors de l\'enregistrement: $e');
      return false;
    }
  }

  // Supprimer un fichier TPC
  Future<bool> deleteTPCFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Parser le contenu TPC
  Map<String, String> _parseTPCContent(String content) {
    final Map<String, String> data = {};
    final lines = content.split('\n');
    
    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      
      final parts = line.split('=');
      if (parts.length >= 2) {
        final key = parts[0].trim();
        final value = parts.sublist(1).join('=').trim();
        data[key] = value;
      }
    }
    
    return data;
  }

  // Construire le contenu TPC
  String _buildTPCContent(Map<String, String> data) {
    final buffer = StringBuffer();
    buffer.writeln('# Fichier de configuration TextPosControl');
    buffer.writeln('# Généré le ${DateTime.now().toIso8601String()}');
    buffer.writeln();
    
    data.forEach((key, value) {
      buffer.writeln('$key=$value');
    });
    
    return buffer.toString();
  }

  // Filtrer les fichiers par recherche
  List<TPCFile> filterTPCFiles(List<TPCFile> files, String query) {
    if (query.isEmpty) return files;
    
    final lowercaseQuery = query.toLowerCase();
    return files.where((file) {
      // Recherche dans le nom du fichier
      if (file.fileName.toLowerCase().contains(lowercaseQuery)) return true;
      
      // Recherche dans les données
      return file.data.entries.any((entry) {
        return entry.key.toLowerCase().contains(lowercaseQuery) ||
               entry.value.toLowerCase().contains(lowercaseQuery);
      });
    }).toList();
  }

  // Exporter les données pour affichage
  static List<String> getDisplayKeys() {
    return [
      'TYPE_TISSU',
      'NOMBRE_PLIAGES',
      'POSITION_X',
      'POSITION_Y',
      'VITESSE',
    ];
  }

  static String getDisplayName(String key) {
    final map = {
      'TYPE_TISSU': 'Type de tissu',
      'NOMBRE_PLIAGES': 'Nombre de pliages',
      'POSITION_X': 'Position X',
      'POSITION_Y': 'Position Y',
      'VITESSE': 'Vitesse',
    };
    return map[key] ?? key;
  }

  // Mis à jour des données
  Future<bool> updateTPCFile(String filePath, Map<String, String> newData) async {
    try {
      final content = _buildTPCContent(newData);
      final encryptedContent = await EncryptionService.encrypt(content, _password);
      final file = File(filePath);
      await file.writeAsString(encryptedContent);
      return true;
    } catch (e) {
      print('Erreur updateTPCFile: $e');
      return false;
    }
  }
}