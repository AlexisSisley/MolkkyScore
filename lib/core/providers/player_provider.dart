// --- MODIFIÉ: import 'dart:io' (avec les deux-points) ---
import 'dart:io'; 
// --- MODIFIÉ: import 'dart:async' (avec les deux-points) ---
import 'dart:async'; 
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:molkky_score/models/player.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p; 
import 'package:uuid/uuid.dart';

const String _kPlayerBoxName = 'players';
const _uuid = Uuid();

// 1. Provider pour la "Box" Hive
final playerBoxProvider = FutureProvider<Box<Player>>((ref) async {
  return await Hive.openBox<Player>(_kPlayerBoxName);
});

// 2. Le StateNotifier
class PlayerNotifier extends StateNotifier<List<Player>> {
  final Ref _ref;
  Box<Player>? _box;

  final Completer<bool> _isLoaded = Completer();
  Future<bool> get isLoaded => _isLoaded.future;

  PlayerNotifier(this._ref) : super([]) {
    _init();
  }

  // Initialisation et chargement des joueurs
  Future<void> _init() async {
    _box = await _ref.read(playerBoxProvider.future);
    _loadPlayers();
    
    // Écouter les changements dans la box pour rafraîchir l'état
    _box!.watch().listen((_) => _loadPlayers());

    _isLoaded.complete(true);
  }

  // Charger et trier les joueurs
  void _loadPlayers() {
    if (_box == null) return;
    final players = _box!.values.toList();
    // Tri par ordre alphabétique
    players.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    state = players;
  }

  // Sauvegarder/Copier une image dans le stockage de l'app
  Future<String?> _saveImage(File imageFile) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      // Utilise un nom de fichier unique pour éviter les conflits
      final fileName = '${_uuid.v4()}.jpg';
      final newPath = p.join(appDir.path, fileName);
      
      await imageFile.copy(newPath);
      return newPath;
    } catch (e) {
      print("Erreur sauvegarde image: $e");
      return null;
    }
  }

  // Supprimer une image du stockage
  Future<void> _deleteImage(String? imagePath) async {
    if (imagePath == null) return;
    try {
      final imageFile = File(imagePath);
      if (await imageFile.exists()) {
        await imageFile.delete();
      }
    } catch (e) {
      print("Erreur suppression image: $e");
    }
  }

  // --- MÉTHODE MODIFIÉE ---
  // Ajouter un joueur
  Future<void> addPlayer(String name, File? originalImageFile, File? croppedImageFile) async {
    if (_box == null || name.trim().isEmpty) return;

    String? savedOriginalPath;
    String? savedCroppedPath;

    if (originalImageFile != null) {
      savedOriginalPath = await _saveImage(originalImageFile);
    }
    if (croppedImageFile != null) {
      savedCroppedPath = await _saveImage(croppedImageFile);
    }

    final newPlayer = Player(
      id: _uuid.v4(),
      name: name.trim(),
      imagePath: savedCroppedPath,
      originalImagePath: savedOriginalPath,
    );

    await _box!.put(newPlayer.id, newPlayer);
  }
  // --- FIN MODIFICATION ---


  // --- MÉTHODE MODIFIÉE ---
  // Modifier un joueur
  Future<void> editPlayer({
    required String id,
    required String newName,
    File? newOriginalFile,
    File? newCroppedFile,
    bool removeImage = false,
  }) async {
    if (_box == null) return;

    final player = _box!.get(id);
    if (player == null) return;

    String? finalImagePath = player.imagePath;
    String? finalOriginalPath = player.originalImagePath;

    // 1. Gérer la suppression d'image
    if (removeImage) {
      await _deleteImage(player.imagePath);
      await _deleteImage(player.originalImagePath);
      finalImagePath = null;
      finalOriginalPath = null;
    }

    // 2. Gérer l'ajout/remplacement d'une *nouvelle* image (original + recadrée)
    if (newOriginalFile != null && newCroppedFile != null) {
      // Supprimer les anciennes images
      await _deleteImage(finalImagePath);
      await _deleteImage(finalOriginalPath);
      
      // Sauvegarder les nouvelles
      finalImagePath = await _saveImage(newCroppedFile);
      finalOriginalPath = await _saveImage(newOriginalFile);
    }
    // 3. Gérer un *recadrage* (seulement la version recadrée change)
    else if (newCroppedFile != null) {
      // Supprimer seulement l'ancienne image recadrée
      await _deleteImage(finalImagePath);
      // Sauvegarder la nouvelle
      finalImagePath = await _saveImage(newCroppedFile);
      // L'original (finalOriginalPath) ne change pas
    }


    // 4. Mettre à jour le joueur
    final updatedPlayer = Player(
      id: id,
      name: newName.trim(),
      imagePath: finalImagePath,
      originalImagePath: finalOriginalPath,
    );

    await _box!.put(id, updatedPlayer);
  }
  // --- FIN MODIFICATION ---

  // --- MÉTHODE MODIFIÉE ---
  // Supprimer un joueur
  Future<void> deletePlayer(String id) async {
    if (_box == null) return;

    final player = _box!.get(id);

    // Supprime les *deux* images associées
    if (player != null) {
      await _deleteImage(player.imagePath);
      await _deleteImage(player.originalImagePath);
    }

    await _box!.delete(id);
  }
  // --- FIN MODIFICATION ---
}

// 3. Le Provider
final playerProvider = StateNotifierProvider<PlayerNotifier, List<Player>>((ref) {
  return PlayerNotifier(ref);
});