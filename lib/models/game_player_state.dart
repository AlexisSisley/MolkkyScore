// Fichier : lib/models/game_player_state.dart

// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:molkky_score/models/player.dart';

// Statut du joueur dans la partie
enum PlayerStatus { playing, eliminated, won }

class GamePlayerState {
  final Player player; // Le joueur (depuis Hive)
  final int score;
  final int errors;
  final PlayerStatus status;
  final int playOrder; // L'ordre de jeu (0, 1, 2...)
  final int? rank; // 1er, 2ème, 3ème...
  final int totalThrows;
  final int totalMisses;

  // --- NOUVEAU : GESTION D'ÉQUIPE ---
  final String teamId; // Ex: "team_1", "team_2"
  final String teamName; // Ex: "Les As", "Les Zéros"
  // --- FIN NOUVEAU ---

  GamePlayerState({
    required this.player,
    required this.playOrder,
    this.score = 0,
    this.errors = 0,
    this.status = PlayerStatus.playing,
    this.rank,
    this.totalThrows = 0,
    this.totalMisses = 0,
    // --- NOUVEAU (avec valeurs par défaut si solo) ---
    String? teamId,
    String? teamName,
  }) : this.teamId = teamId ?? player.id, // En solo, l'ID d'équipe est l'ID du joueur
       this.teamName = teamName ?? player.name; // En solo, le nom d'équipe est le nom du joueur

  // copyWith est essentiel pour la gestion d'état immuable
  GamePlayerState copyWith({
    int? score,
    int? errors,
    PlayerStatus? status,
    int? rank,
    bool setRankToNull = false,
    int? totalThrows,
    int? totalMisses,
    // --- NOUVEAU (on ne modifie pas l'équipe en cours de jeu) ---
  }) {
    return GamePlayerState(
      player: player,
      playOrder: playOrder,
      score: score ?? this.score,
      errors: errors ?? this.errors,
      status: status ?? this.status,
      rank: setRankToNull ? null : (rank ?? this.rank),
      totalThrows: totalThrows ?? this.totalThrows,
      totalMisses: totalMisses ?? this.totalMisses,
      // --- NOUVEAU : On propage les infos d'équipe ---
      teamId: teamId,
      teamName: teamName,
      // --- FIN NOUVEAU ---
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'playerId': player.id,
      'score': score,
      'errors': errors,
      'status': status.index,
      'playOrder': playOrder,
      'rank': rank,
      'totalThrows': totalThrows,
      'totalMisses': totalMisses,
      // --- NOUVEAU ---
      'teamId': teamId,
      'teamName': teamName,
      // --- FIN NOUVEAU ---
    };
  }

  factory GamePlayerState.fromJson(Map<String, dynamic> json, List<Player> allPlayers) {
    final player = allPlayers.firstWhere(
      (p) => p.id == json['playerId'],
      orElse: () => Player(id: json['playerId'], name: 'Joueur supprimé'),
    );

    return GamePlayerState(
      player: player,
      score: json['score'],
      errors: json['errors'],
      status: PlayerStatus.values[json['status']],
      playOrder: json['playOrder'],
      rank: json['rank'],
      totalThrows: (json['totalThrows'] ?? 0).toInt(),
      totalMisses: (json['totalMisses'] ?? 0).toInt(),
      // --- NOUVEAU (avec fallback pour les anciennes sauvegardes) ---
      teamId: json['teamId'] ?? player.id,
      teamName: json['teamName'] ?? player.name,
      // --- FIN NOUVEAU ---
    );
  }
}