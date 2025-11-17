// Fichier : lib/models/player_stats.dart

import 'package:flutter/foundation.dart';

@immutable
class PlayerStats {
  final String playerId;
  final int totalGamesPlayed;
  final int totalWins;
  final int totalPodiums; // top 3
  final int totalThrows;
  final int totalMisses;
  final int totalPoints; // Somme des scores finaux
  // --- NOUVEAU ---
  final int totalEliminations;
  // --- FIN NOUVEAU ---
  // --- SUPPRIMÉ ---
  // final Duration totalPlayTime;
  // --- FIN SUPPRIMÉ ---

  const PlayerStats({
    required this.playerId,
    required this.totalGamesPlayed,
    required this.totalWins,
    required this.totalPodiums,
    required this.totalThrows,
    required this.totalMisses,
    required this.totalPoints,
    // --- NOUVEAU ---
    required this.totalEliminations,
    // --- FIN NOUVEAU ---
    // --- SUPPRIMÉ ---
    // required this.totalPlayTime,
    // --- FIN SUPPRIMÉ ---
  });

  // Constructeur pour un joueur sans stats
  PlayerStats.zero(this.playerId)
      : totalGamesPlayed = 0,
        totalWins = 0,
        totalPodiums = 0,
        totalThrows = 0,
        totalMisses = 0,
        totalPoints = 0,
        // --- NOUVEAU ---
        totalEliminations = 0;
        // --- FIN NOUVEAU ---
        // --- SUPPRIMÉ ---
        // totalPlayTime = Duration.zero;
        // --- FIN SUPPRIMÉ ---

  // Getters pour les stats calculées
  
  /// Précision (en [0, 1])
  double get accuracy {
    if (totalThrows == 0) return 0.0;
    // Calcule le ratio de lancers réussis
    return (totalThrows - totalMisses) / totalThrows;
  }

  /// Points moyens par lancer (basé sur le score final total)
  double get pointsPerThrow {
    if (totalThrows == 0) return 0.0;
    // Calcule combien de points (finaux) le joueur marque
    // en moyenne par lancer effectué.
    return totalPoints / totalThrows;
  }
  
  // copyWith pour la mise à jour facile
  PlayerStats copyWith({
    int? totalGamesPlayed,
    int? totalWins,
    int? totalPodiums,
    int? totalThrows,
    int? totalMisses,
    int? totalPoints,
    // --- NOUVEAU ---
    int? totalEliminations,
    // --- FIN NOUVEAU ---
    // --- SUPPRIMÉ ---
    // Duration? totalPlayTime,
    // --- FIN SUPPRIMÉ ---
  }) {
    return PlayerStats(
      playerId: playerId,
      totalGamesPlayed: totalGamesPlayed ?? this.totalGamesPlayed,
      totalWins: totalWins ?? this.totalWins,
      totalPodiums: totalPodiums ?? this.totalPodiums,
      totalThrows: totalThrows ?? this.totalThrows,
      totalMisses: totalMisses ?? this.totalMisses,
      totalPoints: totalPoints ?? this.totalPoints,
      // --- NOUVEAU ---
      totalEliminations: totalEliminations ?? this.totalEliminations,
      // --- FIN NOUVEAU ---
      // --- SUPPRIMÉ ---
      // totalPlayTime: totalPlayTime ?? this.totalPlayTime,
      // --- FIN SUPPRIMÉ ---
    );
  }
}