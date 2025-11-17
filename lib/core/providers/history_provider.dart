// Fichier : lib/core/providers/history_provider.dart

import 'dart:async'; 
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:molkky_score/models/active_game_state.dart';
import 'package:molkky_score/models/game_player_state.dart';
import 'package:molkky_score/models/game_result.dart';
import 'package:uuid/uuid.dart';
import 'package:collection/collection.dart';
// --- NOUVEL IMPORT NÉCESSAIRE ---
import 'package:molkky_score/models/settings.dart'; 
// --- FIN NOUVEL IMPORT ---

const String _kGameHistoryBoxName = 'gameHistory';
// --- CORRECTION ICI ---
final _uuid = Uuid();
// --- FIN CORRECTION ---

// 1. Provider pour la "Box" Hive
final historyBoxProvider = FutureProvider<Box<GameResult>>((ref) async {
  return await Hive.openBox<GameResult>(_kGameHistoryBoxName);
});

// 2. Le StateNotifier
class HistoryNotifier extends StateNotifier<List<GameResult>> {
  final Ref _ref;
  Box<GameResult>? _box;
  
  final Completer<void> _initCompleter = Completer<void>();
  Future<void> get _isInitialized => _initCompleter.future; 

  HistoryNotifier(this._ref) : super([]) {
    _init();
  }

  // Initialisation et chargement
  Future<void> _init() async {
    _box = await _ref.read(historyBoxProvider.future); 
    _loadHistory();
    _box!.watch().listen((_) => _loadHistory());
    
    _initCompleter.complete();
  }

  // Charger et trier l'historique (plus récent en premier)
  void _loadHistory() {
    if (_box == null) return;
    final history = _box!.values.toList();
    history.sort((a, b) => b.date.compareTo(a.date)); 
    state = history;
  }

  // MODIFIÉ: Convertit un jeu terminé, le sauvegarde ET le retourne
  Future<GameResult?> saveGameResult(ActiveGameState finishedGame) async {
    await _isInitialized; 
    
    if (_box == null) return null; 

    // Utilise l'helper (MODIFIÉ)
    final gameResult = _createGameResultFromState(finishedGame);
    await _box!.put(gameResult.id, gameResult);
    
    return gameResult;
  }

  // Supprimer une partie de l'historique
  Future<void> deleteGameResult(String id) async {
    await _isInitialized; 
    
    if (_box == null) return;
    await _box!.delete(id);
  }

  // --- MÉTHODE ENTIÈREMENT RECONSTRUITE ---
  // Helper pour convertir l'état de jeu en objet sauvegardable
  GameResult _createGameResultFromState(ActiveGameState gameState) {
    
    // 1. Crée une liste simple de tous les PlayerResult
    List<PlayerResult> allPlayerResults = gameState.players.map((playerState) {
      return PlayerResult(
        playerId: playerState.player.id,
        playerName: playerState.player.name,
        score: playerState.score,
        rank: playerState.status == PlayerStatus.won ? playerState.rank : null,
        wasEliminated: playerState.status == PlayerStatus.eliminated,
        totalThrows: playerState.totalThrows,
        totalMisses: playerState.totalMisses,
      );
    }).toList();

    // 2. Crée la liste des TeamResult
    List<TeamResult> teamResults = [];
    
    if (gameState.gameMode == GameMode.solo) {
      // --- MODE SOLO ---
      // Crée un "TeamResult" pour chaque joueur
      
      // On trie les joueurs pour assigner les rangs
      allPlayerResults.sort((a, b) {
        if (a.rank != null && b.rank != null) return a.rank!.compareTo(b.rank!);
        if (a.rank != null) return -1; 
        if (b.rank != null) return 1;
        if (a.wasEliminated && !b.wasEliminated) return 1; 
        if (!a.wasEliminated && b.wasEliminated) return -1;
        return b.score.compareTo(a.score);
      });
      
      // On assigne les rangs et on crée les TeamResult
      teamResults = allPlayerResults.mapIndexed((index, playerResult) {
        final rank = playerResult.wasEliminated ? null : (index + 1);
        
        // Crée le PlayerResult final avec le bon rang
        final finalPlayerResult = PlayerResult(
          playerId: playerResult.playerId, 
          playerName: playerResult.playerName, 
          score: playerResult.score, 
          rank: rank, // Assigne le rang calculé
          wasEliminated: playerResult.wasEliminated, 
          totalThrows: playerResult.totalThrows, 
          totalMisses: playerResult.totalMisses
        );

        // Crée un TeamResult pour ce joueur solo
        return TeamResult(
          teamId: finalPlayerResult.playerId,
          teamName: finalPlayerResult.playerName,
          teamScore: finalPlayerResult.score,
          teamRank: finalPlayerResult.rank,
          playerResults: [finalPlayerResult], // Liste avec un seul joueur
        );
      }).toList();

    } else {
      // --- MODE ÉQUIPE ---
      // On regroupe les joueurs par équipe
      final playersByTeamId = groupBy(gameState.players, (p) => p.teamId);
      
      // On crée un TeamResult par groupe
      teamResults = playersByTeamId.entries.map((entry) {
        final teamId = entry.key;
        final teamPlayers = entry.value;
        
        // Récupère le premier joueur pour le nom et le statut
        final refPlayer = teamPlayers.first;
        final teamScore = gameState.teamScores[teamId] ?? 0;
        
        // Si un joueur de l'équipe a gagné, l'équipe a gagné
        int? teamRank;
        if (refPlayer.status == PlayerStatus.won) {
          teamRank = refPlayer.rank;
        }

        // Crée la liste des PlayerResult pour cette équipe
        final teamPlayerResults = teamPlayers.map((p) {
          return allPlayerResults.firstWhere((pr) => pr.playerId == p.player.id);
        }).toList();
        
        return TeamResult(
          teamId: teamId,
          teamName: refPlayer.teamName,
          teamScore: teamScore,
          teamRank: teamRank,
        
          playerResults: teamPlayerResults,
        );
      }).toList();
      
      // On trie les équipes
      teamResults.sort((a, b) {
        if (a.teamRank != null && b.teamRank != null) return a.teamRank!.compareTo(b.teamRank!);
        if (a.teamRank != null) return -1;
        if (b.teamRank != null) return 1;

        // --- CORRECTION APPORTÉE ICI ---
        // Vérifie si les équipes sont éliminées
        // (en regardant si tous les joueurs de l'équipe le sont)
        final bool aElim = a.playerResults.every((p) => p.wasEliminated);
        final bool bElim = b.playerResults.every((p) => p.wasEliminated);

        if (aElim && !bElim) return 1; // L'équipe A est éliminée, B ne l'est pas
        if (!aElim && bElim) return -1; // L'équipe B est éliminée, A ne l'est pas
        // --- FIN CORRECTION ---

        // Les deux sont en jeu ou les deux sont éliminées -> tri par score
        return b.teamScore.compareTo(a.teamScore);
      });

      // On assigne les rangs finaux aux équipes
      teamResults = teamResults.mapIndexed((index, teamResult) {
        // Crée une NOUVELLE instance de TeamResult avec le rang correct
        return TeamResult(
          teamId: teamResult.teamId, 
          teamName: teamResult.teamName, 
          teamScore: teamResult.teamScore, 
          teamRank: index + 1, // Assigne le rang final
          playerResults: teamResult.playerResults
        );
      }).toList();
    }

    // 3. Crée l'objet GameResult final
    return GameResult(
      id: _uuid.v4(),
      date: DateTime.now(),
      teamResults: teamResults, // <-- CHAMP CORRIGÉ
      durationInSeconds: gameState.totalPlayTime.inSeconds,
      gameMode: gameState.gameMode, // <-- CHAMP AJOUTÉ
    );
  }
  // --- FIN DE LA MÉTHODE RECONSTRUITE ---
}

// 3. Le Provider
final historyProvider = StateNotifierProvider<HistoryNotifier, List<GameResult>>((ref) {
  return HistoryNotifier(ref);
});