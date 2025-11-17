// Fichier : lib/models/game_result.dart

import 'package:hive/hive.dart';
import 'package:molkky_score/models/settings.dart'; // <-- L'IMPORT AJOUTÉ

part 'game_result.g.dart'; // Fichier qui sera généré

// Résultat simplifié d'un joueur (utilisé dans TeamResult)
@HiveType(typeId: 2)
class PlayerResult extends HiveObject {
  @HiveField(0)
  final String playerId;

  @HiveField(1)
  final String playerName;

  @HiveField(2)
  final int score; // Score individuel du joueur

  @HiveField(3)
  final int? rank; // Rang individuel (peut être non pertinent en équipe)

  @HiveField(4)
  final bool wasEliminated;

  @HiveField(5)
  final int totalThrows;

  @HiveField(6)
  final int totalMisses;

  PlayerResult({
    required this.playerId,
    required this.playerName,
    required this.score,
    this.rank,
    required this.wasEliminated,
    this.totalThrows = 0,
    this.totalMisses = 0,
  });

  // --- AJOUT POUR L'EXPORT/IMPORT JSON ---
  Map<String, dynamic> toJson() {
    return {
      'playerId': playerId,
      'playerName': playerName,
      'score': score,
      'rank': rank,
      'wasEliminated': wasEliminated,
      'totalThrows': totalThrows,
      'totalMisses': totalMisses,
    };
  }

  factory PlayerResult.fromJson(Map<String, dynamic> json) {
    return PlayerResult(
      playerId: json['playerId'] as String,
      playerName: json['playerName'] as String,
      score: (json['score'] as num).toInt(),
      rank: json['rank'] as int?,
      wasEliminated: json['wasEliminated'] as bool,
      totalThrows: (json['totalThrows'] as num?)?.toInt() ?? 0,
      totalMisses: (json['totalMisses'] as num?)?.toInt() ?? 0,
    );
  }
  // --- FIN AJOUT ---
}

// --- NOUVELLE CLASSE : RÉSULTAT D'ÉQUIPE ---
@HiveType(typeId: 3) // Nouvel ID de type !
class TeamResult extends HiveObject {
  @HiveField(0)
  final String teamId;

  @HiveField(1)
  final String teamName;

  @HiveField(2)
  final int teamScore; // Score total de l'équipe

  @HiveField(3)
  final int? teamRank; // 1, 2, 3...

  @HiveField(4)
  final List<PlayerResult> playerResults; // Joueurs de cette équipe

  TeamResult({
    required this.teamId,
    required this.teamName,
    required this.teamScore,
    this.teamRank,
    required this.playerResults,
  });

  // --- AJOUT POUR L'EXPORT/IMPORT JSON ---
  Map<String, dynamic> toJson() {
    return {
      'teamId': teamId,
      'teamName': teamName,
      'teamScore': teamScore,
      'teamRank': teamRank,
      'playerResults': playerResults.map((p) => p.toJson()).toList(),
    };
  }

  factory TeamResult.fromJson(Map<String, dynamic> json) {
    return TeamResult(
      teamId: json['teamId'] as String,
      teamName: json['teamName'] as String,
      teamScore: (json['teamScore'] as num).toInt(),
      teamRank: json['teamRank'] as int?,
      playerResults: (json['playerResults'] as List)
          .map((p) => PlayerResult.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
  // --- FIN AJOUT ---
}
// --- FIN NOUVELLE CLASSE ---

// L'objet complet de la partie sauvegardée
@HiveType(typeId: 1)
class GameResult extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime date;

  // --- MODIFIÉ : Stocke maintenant des TeamResult ---
  @HiveField(2)
  final List<TeamResult> teamResults; // Liste des résultats d'équipe
  // --- FIN MODIFICATION ---

  @HiveField(3)
  final int durationInSeconds;

  // --- NOUVEAU : Stocke le mode de jeu ---
  @HiveField(4)
  final GameMode gameMode;
  // --- FIN NOUVEAU ---

  GameResult({
    required this.id,
    required this.date,
    // --- MODIFIÉ ---
    required this.teamResults,
    // --- FIN MODIFICATION ---
    this.durationInSeconds = 0,
    // --- NOUVEAU (par défaut à solo pour les anciennes parties) ---
    this.gameMode = GameMode.solo,
    // --- FIN NOUVEAU ---
  });

  // --- HELPER MODIFIÉ ---
  // Helper pour trouver l'équipe gagnante
  TeamResult? get winnerTeam {
    try {
      return teamResults.firstWhere((t) => t.teamRank == 1);
    } catch (e) {
      return null;
    }
  }

  // Helper pour l'ancien code (compatibilité)
  PlayerResult? get winner {
    try {
      return winnerTeam?.playerResults.first;
    } catch (e) {
      return null;
    }
  }

  // Helper pour compatibilité
  List<PlayerResult> get playerResults {
    // Aplatit tous les joueurs de toutes les équipes
    return teamResults.expand((team) => team.playerResults).toList();
  }
  // --- FIN MODIFICATION ---

  // --- AJOUT POUR L'EXPORT/IMPORT JSON ---
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'teamResults': teamResults.map((t) => t.toJson()).toList(),
      'durationInSeconds': durationInSeconds,
      'gameMode': gameMode.index,
    };
  }

  factory GameResult.fromJson(Map<String, dynamic> json) {
    return GameResult(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      teamResults: (json['teamResults'] as List)
          .map((t) => TeamResult.fromJson(t as Map<String, dynamic>))
          .toList(),
      durationInSeconds: (json['durationInSeconds'] as num?)?.toInt() ?? 0,
      gameMode: GameMode
          .values[(json['gameMode'] as int?) ?? GameMode.solo.index],
    );
  }
  // --- FIN AJOUT ---
}