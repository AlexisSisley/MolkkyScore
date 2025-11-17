// Fichier : lib/core/providers/backup_provider.dart

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/history_provider.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/models/game_result.dart';
import 'package:molkky_score/models/player.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
// --- NOUVEL IMPORT NÉCESSAIRE ---
import 'package:file_picker/file_picker.dart';
// --- FIN NOUVEL IMPORT ---

// 1. Définir les états pour le provider
enum BackupStatus { idle, loading, success, error }

@immutable
class BackupState {
  final BackupStatus status;
  final String? message;
  // --- NOUVEAU CHAMP POUR DISTINGUER IMPORT/EXPORT ---
  final bool isImportSuccess;
  // --- FIN NOUVEAU ---

  const BackupState({
    this.status = BackupStatus.idle, 
    this.message,
    this.isImportSuccess = false, // Par défaut
  });

  // Helper pour la copie
  BackupState copyWith({
    BackupStatus? status,
    String? message,
    bool? isImportSuccess,
  }) {
    return BackupState(
      status: status ?? this.status,
      message: message ?? this.message,
      isImportSuccess: isImportSuccess ?? this.isImportSuccess,
    );
  }
}

// 2. Le StateNotifier
class BackupNotifier extends StateNotifier<BackupState> {
  final Ref _ref;

  BackupNotifier(this._ref) : super(const BackupState());

  /// Exporte toutes les données (joueurs et historique) dans un fichier JSON.
  Future<void> exportData() async {
    state = const BackupState(status: BackupStatus.loading);

    try {
      // 1. Récupérer les données des box
      final playerBox = await _ref.read(playerBoxProvider.future);
      
      // --- CORRECTION APPLIQUÉE ICI ---
      // On utilise historyBoxProvider (le FutureProvider) et non historyProvider
      final historyBox = await _ref.read(historyBoxProvider.future);
      // --- FIN CORRECTION ---

      final players = playerBox.values.toList();
      final history = historyBox.values.toList();

      // 2. Convertir les données en JSON
      // (Nécessite que les modèles aient une méthode toJson())
      final backupData = {
        'players': players.map((p) => p.toJson()).toList(),
        'history': history.map((h) => h.toJson()).toList(),
      };

      final jsonString = jsonEncode(backupData);

      // 3. Créer un fichier temporaire
      final tempDir = await getTemporaryDirectory();
      final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final backupFile = File('${tempDir.path}/molkky_score_backup_$date.json');

      await backupFile.writeAsString(jsonString);

      // 4. Partager le fichier
      await Share.shareXFiles(
        [XFile(backupFile.path)],
        text: 'Sauvegarde Mölkky Score',
        subject: 'Mölkky Score Backup $date',
      );

      // 5. Nettoyer le fichier temporaire (optionnel, le SE s'en charge)
      // await backupFile.delete();

      state = const BackupState(status: BackupStatus.success, isImportSuccess: false);
    } catch (e) {
      debugPrint("Erreur export: $e");
      state = BackupState(status: BackupStatus.error, message: e.toString());
    } finally {
      // Retour à l'état idle après un court instant
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        state = const BackupState(status: BackupStatus.idle);
      }
    }
  }

  // --- MÉTHODE DÉCOMMENTÉE ET COMPLÉTÉE ---
  Future<void> importData() async {
    state = const BackupState(status: BackupStatus.loading);
    try {
      // 1. Ouvrir le sélecteur de fichiers
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) {
        state = const BackupState(status: BackupStatus.idle); // Annulé par l'utilisateur
        return;
      }

      final file = File(result.files.single.path!);
      
      // 2. Lire le fichier
      final jsonString = await file.readAsString();
      final backupData = jsonDecode(jsonString);

      // 3. Parser les données
      final playersList = (backupData['players'] as List)
          .map((p) => Player.fromJson(p))
          .toList();
      final historyList = (backupData['history'] as List)
          .map((h) => GameResult.fromJson(h))
          .toList();

      // 4. Récupérer les box
      final playerBox = await _ref.read(playerBoxProvider.future);
      final historyBox = await _ref.read(historyBoxProvider.future);

      // 5. Nettoyer les box actuelles
      await playerBox.clear();
      await historyBox.clear();

      // 6. Insérer les nouvelles données
      await playerBox.putAll({for (var p in playersList) p.id: p});
      await historyBox.putAll({for (var h in historyList) h.id: h});

      // Les providers qui écoutent les box (watch()) se mettront à jour
      state = const BackupState(status: BackupStatus.success, isImportSuccess: true);
    } catch (e) {
      debugPrint("Erreur import: $e");
      state = BackupState(status: BackupStatus.error, message: "Erreur lors de la lecture du fichier : ${e.toString()}");
    } finally {
      // Retour à l'état idle après un court instant
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        state = const BackupState(status: BackupStatus.idle);
      }
    }
  }
  // --- FIN DE LA MÉTHODE ---
}

// 3. Le Provider
final backupProvider = StateNotifierProvider<BackupNotifier, BackupState>((ref) {
  return BackupNotifier(ref);
});