// Fichier : lib/models/active_game_state.dart

// ignore_for_file: public_member_api_docs, sort_constructors_first
// ignore: unused_import
import 'package:collection/collection.dart';
import 'package:molkky_score/models/game_player_state.dart';
import 'package:molkky_score/models/settings.dart';
import 'package:molkky_score/models/player.dart';

enum GameStatus { playing, finished }

class ActiveGameState {
  final List<GamePlayerState> players; // Liste plate des joueurs (A1, B1, A2, B2...)
  final int currentPlayerIndex;
  final GameStatus status;
  final List<String> currentTurnLogs;
  final AppSettings gameSettings;
  final List<ActiveGameState> _history;
  final Duration totalPlayTime;
  final DateTime? lastStartTime;

  // --- NOUVEAU : GESTION D'ÉQUIPE ---
  final GameMode gameMode;
  final Map<String, int> teamScores; // Map<teamId, score>
  // --- FIN NOUVEAU ---

  ActiveGameState({
    required this.players,
    required this.currentPlayerIndex,
    required this.gameSettings,
    this.status = GameStatus.playing,
    this.currentTurnLogs = const [],
    List<ActiveGameState>? history,
    this.totalPlayTime = Duration.zero,
    this.lastStartTime,
    // --- NOUVEAU (avec valeurs par défaut) ---
    this.gameMode = GameMode.solo,
    Map<String, int>? teamScores,
  }) : _history = history ?? [],
       // Initialise les scores d'équipe si non fournis
       this.teamScores = teamScores ?? _calculateTeamScores(players, gameMode);


  // --- NOUVEL HELPER PRIVÉ ---
  // Calcule les scores initiaux (ou recalculés)
  static Map<String, int> _calculateTeamScores(List<GamePlayerState> players, GameMode gameMode) {
    if (gameMode == GameMode.solo) {
      // En solo, chaque joueur est une "équipe"
      return { for (var p in players) p.player.id : p.score };
    } else {
      // En équipe, on groupe par teamId et on somme les scores
      final Map<String, int> scores = {};
      for (var p in players) {
        scores[p.teamId] = (scores[p.teamId] ?? 0) + p.score;
      }
      return scores;
    }
  }
  // --- FIN NOUVEL HELPER ---


  GamePlayerState get currentPlayer => players[currentPlayerIndex];
  bool get canUndo => _history.isNotEmpty;
  
  // --- GETTER MODIFIÉ ---
  // Ce getter trie maintenant les équipes (en mode équipe) ou les joueurs (en solo)
  List<GamePlayerState> get sortedPlayersForDisplay {
    
    if (gameMode == GameMode.solo) {
      // Logique de tri solo (inchangée)
      List<GamePlayerState> sortedList = List.from(players);
      sortedList.sort((a, b) {
        if (a.status == PlayerStatus.eliminated && b.status != PlayerStatus.eliminated) return 1;
        if (a.status != PlayerStatus.eliminated && b.status == PlayerStatus.eliminated) return -1;
        if (a.status == PlayerStatus.eliminated && b.status == PlayerStatus.eliminated) {
          return a.playOrder.compareTo(b.playOrder);
        }
        if (a.status == PlayerStatus.won && b.status != PlayerStatus.won) return -1;
        if (a.status != PlayerStatus.won && b.status == PlayerStatus.won) return 1;
        if (a.status == PlayerStatus.won && b.status == PlayerStatus.won) {
          return a.rank!.compareTo(b.rank!);
        }
        if (a.score != b.score) return b.score.compareTo(a.score);
        return a.playOrder.compareTo(b.playOrder);
      });
      return sortedList;
    } 
    else {
      // --- NOUVELLE LOGIQUE DE TRI ÉQUIPE ---
      // 1. Groupe les joueurs par équipe
      final teams = groupBy(players, (p) => p.teamId);
      
      // 2. Crée une liste triable basée sur le score de l'équipe
      final sortedTeamKeys = teams.keys.toList();
      sortedTeamKeys.sort((teamIdA, teamIdB) {
        final scoreA = teamScores[teamIdA] ?? 0;
        final scoreB = teamScores[teamIdB] ?? 0;
        
        // TODO: Gérer le statut "won" ou "eliminated" pour une équipe
        
        // Tri simple par score décroissant
        return scoreB.compareTo(scoreA);
      });

      // 3. Aplatit la liste en gardant les membres de l'équipe groupés
      final List<GamePlayerState> sortedList = [];
      for (final teamId in sortedTeamKeys) {
        sortedList.addAll(teams[teamId]!);
      }
      return sortedList;
      // --- FIN NOUVELLE LOGIQUE ---
    }
  }

  // --- Méthodes ---
  ActiveGameState copyWith({
    List<GamePlayerState>? players,
    int? currentPlayerIndex,
    GameStatus? status,
    List<String>? currentTurnLogs,
    List<ActiveGameState>? history,
    Duration? totalPlayTime,
    DateTime? lastStartTime,
    // --- NOUVEAU ---
    GameMode? gameMode,
    Map<String, int>? teamScores,
    // --- FIN NOUVEAU ---
  }) {
    return ActiveGameState(
      players: players ?? this.players,
      currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
      gameSettings: gameSettings,
      status: status ?? this.status,
      currentTurnLogs: currentTurnLogs ?? this.currentTurnLogs,
      history: history ?? _history,
      totalPlayTime: totalPlayTime ?? this.totalPlayTime,
      lastStartTime: lastStartTime,
      // --- NOUVEAU ---
      gameMode: gameMode ?? this.gameMode,
      teamScores: teamScores ?? this.teamScores,
      // --- FIN NOUVEAU ---
    );
  }
  
  ActiveGameState saveToHistory() {
    final stateToSave = this.copyWith(history: []);
    final newHistory = List<ActiveGameState>.from(_history)..add(stateToSave);
    return copyWith(history: newHistory, currentTurnLogs: []);
  }

  ActiveGameState restoreFromHistory() {
    if (!canUndo) return this;
    final lastState = _history.last;
    return lastState.copyWith(
      currentTurnLogs: ['Annulation du dernier coup.'],
      history: List<ActiveGameState>.from(_history)..removeLast(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'players': players.map((p) => p.toJson()).toList(),
      'currentPlayerIndex': currentPlayerIndex,
      'status': status.index,
      'currentTurnLogs': currentTurnLogs,
      'gameSettings': gameSettings.toJson(),
      'totalPlayTimeInSeconds': totalPlayTime.inSeconds,
      'lastStartTimeIso': lastStartTime?.toIso8601String(),
      // --- NOUVEAU ---
      'gameMode': gameMode.index,
      'teamScores': teamScores,
      // --- FIN NOUVEAU ---
    };
  }

  factory ActiveGameState.fromJson(Map<String, dynamic> json, List<Player> allPlayers) {
    // --- NOUVEAU : Récupère le mode de jeu ---
    final gameMode = GameMode.values[(json['gameMode'] ?? GameMode.solo.index).toInt()];
    // --- FIN NOUVEAU ---

    final players = (json['players'] as List)
          .map((p) => GamePlayerState.fromJson(p, allPlayers))
          .toList();
          
    // --- NOUVEAU : Récupère les scores d'équipe ---
    Map<String, int>? teamScores;
    if (json['teamScores'] != null) {
      teamScores = Map<String, int>.from(json['teamScores']);
    }
    // --- FIN NOUVEAU ---

    return ActiveGameState(
      players: players,
      currentPlayerIndex: json['currentPlayerIndex'],
      status: GameStatus.values[json['status']],
      currentTurnLogs: List<String>.from(json['currentTurnLogs']),
      gameSettings: AppSettings.fromJson(json['gameSettings']),
      history: [], 
      totalPlayTime: Duration(seconds: (json['totalPlayTimeInSeconds'] ?? 0).toInt()),
      lastStartTime: null,
      // --- NOUVEAU ---
      gameMode: gameMode,
      teamScores: teamScores, // Sera recalculé s'il est null
      // --- FIN NOUVEAU ---
    );
  }
}