// Fichier : lib/core/providers/game_provider.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/models/active_game_state.dart';
import 'package:molkky_score/models/game_player_state.dart';
import 'package:molkky_score/models/player.dart';
import 'package:molkky_score/models/settings.dart'; // Importé
import 'package:molkky_score/core/providers/settings_provider.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
// import 'package:molkky_score/core/providers/history_provider.dart'; // Inutile ici
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart'; 

// ... (providers et début de la classe GameNotifier inchangés)
// --- Provider de Sélection (inchangé) ---
final selectedPlayersProvider = StateProvider<Set<String>>((ref) {
  return {};
});

const String _kActiveGameKey = 'activeGame';

// --- Provider du Jeu Actif ---
class GameNotifier extends StateNotifier<ActiveGameState?> {
  final SharedPreferences _prefs;
  final Ref _ref;

  GameNotifier(this._prefs, this._ref) : super(null) {
    _init();
  }

  Future<void> _init() async {
    // ... (méthode _init inchangée)
    final playerBox = await _ref.read(playerBoxProvider.future);
    final allPlayers = playerBox.values.toList();
    final jsonString = _prefs.getString(_kActiveGameKey);
    if (jsonString != null) {
      try {
        state = ActiveGameState.fromJson(jsonDecode(jsonString), allPlayers);
        
        if (state != null) {
          // --- MODIFIÉ : Reprise de la partie ---
          state = state!.copyWith(lastStartTime: DateTime.now());
          // Active la veille
          WakelockPlus.enable();
          // --- FIN MODIFICATION ---
        }
      } catch (e) {
        debugPrint("Erreur chargement partie: $e");
        state = null;
        await _saveGame();
      }
    }
  }


  Future<void> _saveGame() async {
    // ... (méthode _saveGame inchangée)
    if (state == null || state!.status == GameStatus.finished) {
      await _prefs.remove(_kActiveGameKey);
    } else {
      await _prefs.setString(_kActiveGameKey, jsonEncode(state!.toJson()));
    }
  }

  // --- MODIFICATION : Démarrer une nouvelle partie ---
  // Accepte maintenant GamePlayerState et GameMode
  void startNewGame(
    List<GamePlayerState> gamePlayers, 
    AppSettings settings, 
    GameMode gameMode
  ) {
    
    state = ActiveGameState(
      players: gamePlayers, // Utilise la liste pré-construite
      currentPlayerIndex: 0,
      gameSettings: settings,
      gameMode: gameMode, // Passe le mode de jeu
      // Le constructeur d'ActiveGameState s'occupe de calculer le teamScores
      totalPlayTime: Duration.zero,
      lastStartTime: DateTime.now(),
    );
    
    WakelockPlus.enable();
    _saveGame();
  }
  // --- FIN MODIFICATION ---
  
  // --- MODIFICATION : Marquer un score ---
  void registerScore(int score) {
    if (state == null) return;
    state = state!.saveToHistory();
    List<String> logs = [];
    
    final currentPlayer = state!.currentPlayer;
    final int targetScore = state!.gameSettings.quickGame ? 30 : 50;
    final int resetScore = state!.gameSettings.quickGame ? 15 : 25;
    
    // Nouveaux états (joueurs et scores d'équipe)
    List<GamePlayerState> newPlayers = List.from(state!.players);
    Map<String, int> newTeamScores = Map.from(state!.teamScores);
    
    GamePlayerState updatedPlayer;
    bool gameIsWon = false;

    // --- LOGIQUE UNIVERSELLE : Mise à jour du joueur ---
    // Le joueur a lancé, on met à jour ses stats individuelles
    updatedPlayer = currentPlayer.copyWith(
      score: currentPlayer.score + score, // Score individuel
      errors: 0,
      totalThrows: currentPlayer.totalThrows + 1,
    );
    newPlayers[state!.currentPlayerIndex] = updatedPlayer;
    logs.add("${currentPlayer.player.name} (${currentPlayer.teamName}) a marqué $score points.");


    // --- LOGIQUE CONDITIONNELLE (SOLO vs ÉQUIPE) ---
    if (state!.gameMode == GameMode.solo) {
      
      // --- LOGIQUE SOLO (Ancienne logique) ---
      final int oldScore = currentPlayer.score;
      int newPlayerScore = oldScore + score;

      if (newPlayerScore == targetScore) {
        gameIsWon = true;
        final rank = state!.players.where((p) => p.status == PlayerStatus.won).length + 1;
        updatedPlayer = updatedPlayer.copyWith(
          status: PlayerStatus.won,
          rank: rank,
        );
        logs.add("🎉 ${currentPlayer.player.name} a gagné la partie ! (Rang $rank)");
      } 
      else if (newPlayerScore > targetScore) {
        updatedPlayer = updatedPlayer.copyWith(
          score: resetScore, 
          totalMisses: currentPlayer.totalMisses + 1, 
        );
        logs.add("${currentPlayer.player.name} a dépassé $targetScore ! Son score redescend à $resetScore. (Compté comme un échec)");
        newPlayerScore = resetScore;
      }
      
      // Met à jour le joueur (déjà fait au début, mais écrasé si victoire/dépassement)
      newPlayers[state!.currentPlayerIndex] = updatedPlayer;

      // Logique d'échange (seulement en solo)
      if (!gameIsWon && state!.gameSettings.exchangeScores) {
        List<int> exchangeIndices = [];
        for (int i = 0; i < newPlayers.length; i++) {
          if (i != state!.currentPlayerIndex &&
              newPlayers[i].score == newPlayerScore &&
              newPlayers[i].status == PlayerStatus.playing) 
          {
            exchangeIndices.add(i);
          }
        }
        if (exchangeIndices.isNotEmpty) {
          String exchangedNames = "";
          for (int index in exchangeIndices) {
            newPlayers[index] = newPlayers[index].copyWith(score: oldScore);
            exchangedNames += "${newPlayers[index].player.name}, ";
          }
          exchangedNames = exchangedNames.substring(0, exchangedNames.length - 2);
          logs.add("🔄 Échange ! $exchangedNames récupère l'ancien score de ${currentPlayer.player.name} ($oldScore).");
        }
      }
      // --- FIN LOGIQUE SOLO ---

    } else {
      
      // --- LOGIQUE ÉQUIPE ---
      final teamId = currentPlayer.teamId;
      final int oldTeamScore = state!.teamScores[teamId] ?? 0;
      int newTeamScore = oldTeamScore + score;
      
      if (newTeamScore == targetScore) {
        gameIsWon = true;
        final rank = state!.players.where((p) => p.status == PlayerStatus.won).length + 1; // Rang d'équipe
        logs.add("🎉 L'équipe ${currentPlayer.teamName} a gagné la partie ! (Rang $rank)");

        // Applique le statut "won" à tous les joueurs de l'équipe
        for (int i = 0; i < newPlayers.length; i++) {
          if (newPlayers[i].teamId == teamId && newPlayers[i].status == PlayerStatus.playing) {
            newPlayers[i] = newPlayers[i].copyWith(
              status: PlayerStatus.won,
              rank: rank,
            );
          }
        }
        newTeamScores[teamId] = newTeamScore;
      }
      else if (newTeamScore > targetScore) {
        newTeamScore = resetScore;
        newTeamScores[teamId] = newTeamScore;
        // Met à jour le joueur pour compter l'échec
        newPlayers[state!.currentPlayerIndex] = updatedPlayer.copyWith(
          totalMisses: currentPlayer.totalMisses + 1,
        );
        logs.add("L'équipe ${currentPlayer.teamName} a dépassé $targetScore ! Son score redescend à $resetScore. (Compté comme un échec)");
      }
      else {
        // Score normal
        newTeamScores[teamId] = newTeamScore;
      }
      // --- FIN LOGIQUE ÉQUIPE ---
    }


    // --- LOGIQUE DE FIN DE TOUR (COMMUNE) ---

    // Si le jeu est gagné ET qu'on s'arrête au premier
    if (gameIsWon && state!.gameSettings.gameEndCondition == GameEndCondition.stopOnFirstWin) {
      final sessionDuration = state!.lastStartTime != null 
          ? DateTime.now().difference(state!.lastStartTime!) 
          : Duration.zero;
      final finalPlayTime = state!.totalPlayTime + sessionDuration;
      
      state = state!.copyWith(
        players: newPlayers, // Sauvegarde les joueurs gagnants
        teamScores: newTeamScores, // Sauvegarde les scores finaux
        status: GameStatus.finished,
        currentTurnLogs: (logs..add("🏁 Partie terminée !")),
        totalPlayTime: finalPlayTime,
        lastStartTime: null,
      );
      
      WakelockPlus.disable();
      _saveGame();
      return; // Ne pas appeler _nextTurn()
    }

    // Sinon, on continue (ou on a gagné mais on continue pour le rang)
    state = state!.copyWith(
      players: newPlayers, 
      teamScores: newTeamScores,
      currentTurnLogs: logs
    );
    _nextTurn();
    _saveGame();
  }
  // --- FIN MODIFICATION ---


  // 3. Marquer un échec
  void registerMiss() {
    // --- MODIFIÉ : Logique de score d'équipe ---
    if (state == null) return;
    state = state!.saveToHistory();
    List<String> logs = [];
    final currentPlayer = state!.currentPlayer;
    int newErrors = currentPlayer.errors + 1;
    logs.add("❌ ${currentPlayer.player.name} (${currentPlayer.teamName}) a raté son lancer. ($newErrors/3 erreurs)");
    
    GamePlayerState updatedPlayer;
    
    // La logique d'erreur (3 fautes) s'applique toujours au JOUEUR
    if (newErrors == 3) {
      if (state!.gameSettings.threeErrorsRule == ThreeErrorsRule.endGame) {
        updatedPlayer = currentPlayer.copyWith(
          errors: newErrors, 
          status: PlayerStatus.eliminated,
          totalThrows: currentPlayer.totalThrows + 1,
          totalMisses: currentPlayer.totalMisses + 1,
        );
        logs.add("☠️ ${currentPlayer.player.name} est éliminé ! (3 erreurs)");
      } else { 
        // Remise à zéro du score INDIVIDUEL
        updatedPlayer = currentPlayer.copyWith(
          errors: 0, 
          score: 0, // Score individuel à 0
          totalThrows: currentPlayer.totalThrows + 1,
          totalMisses: currentPlayer.totalMisses + 1,
        );
        logs.add("🔄 ${currentPlayer.player.name} a 3 erreurs ! Son score individuel est remis à zéro.");
      }
    } else {
      updatedPlayer = currentPlayer.copyWith(
        errors: newErrors,
        totalThrows: currentPlayer.totalThrows + 1,
        totalMisses: currentPlayer.totalMisses + 1,
      );
    }
    
    List<GamePlayerState> newPlayers = List.from(state!.players);
    newPlayers[state!.currentPlayerIndex] = updatedPlayer;
    
    // --- NOUVEAU : Recalculer le score de l'équipe si reset ---
    Map<String, int> newTeamScores = Map.from(state!.teamScores);
    if (state!.gameMode == GameMode.team && newErrors == 3 && state!.gameSettings.threeErrorsRule == ThreeErrorsRule.resetScore) {
      final teamId = currentPlayer.teamId;
      // Recalcule le score de l'équipe en additionnant les scores individuels (dont celui remis à zéro)
      int recalculatedTeamScore = 0;
      for (final player in newPlayers) {
        if (player.teamId == teamId) {
          recalculatedTeamScore += player.score;
        }
      }
      newTeamScores[teamId] = recalculatedTeamScore;
      logs.add("Le score de l'équipe ${currentPlayer.teamName} est recalculé : $recalculatedTeamScore pts.");
    }
    // --- FIN NOUVEAU ---

    state = state!.copyWith(
      players: newPlayers, 
      teamScores: newTeamScores,
      currentTurnLogs: logs
    );
    _nextTurn();
    _saveGame();
  }
  // --- FIN MODIFICATION ---

  // 4. Annuler
  void undo() {
    // ... (méthode undo inchangée)
    if (state == null || !state!.canUndo) return;
    final restoredState = state!.restoreFromHistory();
    state = restoredState.copyWith(
      lastStartTime: restoredState.lastStartTime ?? state!.lastStartTime,
    );
    _saveGame();
  }
  
  // 5. Suspendre
  void suspendGame() {
    // ... (méthode suspendGame inchangée)
    if (state == null || state!.lastStartTime == null) return;

    final sessionDuration = DateTime.now().difference(state!.lastStartTime!);
    
    state = state!.copyWith(
      totalPlayTime: state!.totalPlayTime + sessionDuration,
      lastStartTime: null, 
    );
    
    WakelockPlus.disable();
    _saveGame();
  }

  // 6. Terminer la partie (Abandon)
  void endGame() {
    // ... (méthode endGame inchangée)
    state = null;
    WakelockPlus.disable();
    _saveGame();
  }

  // 7. Passer au tour suivant
  void _nextTurn() {
    // ... (méthode _nextTurn inchangée)
    // Cette logique fonctionne parfaitement pour les équipes
    // car 'players' est déjà ordonné (A1, B1, A2, B2...)
    if (state == null) return;
    int nextIndex = (state!.currentPlayerIndex + 1) % state!.players.length;
    
    // On cherche le prochain joueur qui n'est ni 'won' ni 'eliminated'
    while (state!.players[nextIndex].status != PlayerStatus.playing) {
      nextIndex = (nextIndex + 1) % state!.players.length;
      
      // Si on a fait un tour complet
      if (nextIndex == state!.currentPlayerIndex) {
        
        // Si le joueur actuel n'est pas 'playing' non plus, c'est que plus personne ne joue
        if (state!.currentPlayer.status != PlayerStatus.playing) {
          
          final sessionDuration = state!.lastStartTime != null 
              ? DateTime.now().difference(state!.lastStartTime!) 
              : Duration.zero;
          final finalPlayTime = state!.totalPlayTime + sessionDuration;
          
          state = state!.copyWith(
            status: GameStatus.finished,
            currentTurnLogs: (state!.currentTurnLogs..add("🏁 Partie terminée !")),
            totalPlayTime: finalPlayTime,
            lastStartTime: null,
          );

          WakelockPlus.disable();
          return;
        }
        // Si le joueur actuel est le seul encore en jeu, on boucle sur lui-même
        break;
      }
    }
    state = state!.copyWith(currentPlayerIndex: nextIndex);
  }
}

// 8. Le Provider (inchangé)
final activeGameProvider = StateNotifierProvider<GameNotifier, ActiveGameState?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return GameNotifier(prefs, ref);
});