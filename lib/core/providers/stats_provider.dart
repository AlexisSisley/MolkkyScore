// Fichier : lib/core/providers/stats_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/history_provider.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/models/player_stats.dart';
import 'package:molkky_score/models/game_result.dart';
// import 'package:molkky_score/models/head_to_head.dart'; // Supprimé

// --- CLASSE HELPER POUR LES RECORDS ---
class PersonalRecords {
  final int bestWinInThrows; // Le moins de lancers pour gagner
  final double bestAccuracyInGame; // Ratio [0, 1]
  final int gamesPlayed; // Pour savoir si on affiche les records

  PersonalRecords({
    required this.bestWinInThrows,
    required this.bestAccuracyInGame,
    required this.gamesPlayed,
  });

  PersonalRecords.zero()
      : bestWinInThrows = 0,
        bestAccuracyInGame = 0.0,
        gamesPlayed = 0;
}

// --- PROVIDER 1 : STATS GLOBALES ---
final playerStatsProvider = FutureProvider<Map<String, PlayerStats>>((ref) async {
  
  final history = ref.watch(historyProvider);
  final players = ref.watch(playerProvider);

  final Map<String, PlayerStats> statsMap = {};

  for (final player in players) {
    statsMap[player.id] = PlayerStats.zero(player.id);
  }

  for (final game in history) {
    for (final result in game.playerResults) {
      final playerId = result.playerId;
      final currentStats = statsMap[playerId] ?? PlayerStats.zero(playerId);

      statsMap[playerId] = currentStats.copyWith(
        totalGamesPlayed: currentStats.totalGamesPlayed + 1,
        totalWins: currentStats.totalWins + (result.rank == 1 ? 1 : 0),
        totalPodiums: currentStats.totalPodiums +
            (result.rank != null && result.rank! <= 3 ? 1 : 0),
        // --- CORRECTION APPLIQUÉE ---
        totalThrows: currentStats.totalThrows + result.totalThrows.toInt(),
        totalMisses: currentStats.totalMisses + result.totalMisses.toInt(),
        totalPoints: currentStats.totalPoints + result.score.toInt(), 
        // --- FIN CORRECTION ---
        totalEliminations: currentStats.totalEliminations + (result.wasEliminated ? 1 : 0),
      );
    }
  }
  return statsMap;
});


// --- PROVIDER 2 : FORME RÉCENTE (5 DERNIÈRES PARTIES) ---
final recentPlayerStatsProvider = FutureProvider<Map<String, PlayerStats>>((ref) async {
  final history = ref.watch(historyProvider);
  final players = ref.watch(playerProvider);

  final Map<String, PlayerStats> statsMap = {};
  final Map<String, List<PlayerResult>> playerRecentGames = {};

  for (final player in players) {
    statsMap[player.id] = PlayerStats.zero(player.id);
    playerRecentGames[player.id] = [];
  }

  for (final game in history) {
    for (final result in game.playerResults) {
      final playerId = result.playerId;
      if ((playerRecentGames[playerId]?.length ?? 0) < 5) {
        playerRecentGames[playerId]?.add(result);
      }
    }
  }

  for (final playerId in playerRecentGames.keys) {
    final recentGames = playerRecentGames[playerId]!;
    if (recentGames.isEmpty) continue;
    PlayerStats recentStats = PlayerStats.zero(playerId);
    for (final result in recentGames) {
      recentStats = recentStats.copyWith(
        totalGamesPlayed: recentStats.totalGamesPlayed + 1,
        totalWins: recentStats.totalWins + (result.rank == 1 ? 1 : 0),
        totalPodiums: recentStats.totalPodiums +
            (result.rank != null && result.rank! <= 3 ? 1 : 0),
        // --- CORRECTION APPLIQUÉE ---
        totalThrows: recentStats.totalThrows + result.totalThrows.toInt(),
        totalMisses: recentStats.totalMisses + result.totalMisses.toInt(),
        totalPoints: recentStats.totalPoints + result.score.toInt(),
        // --- FIN CORRECTION ---
        totalEliminations: recentStats.totalEliminations + (result.wasEliminated ? 1 : 0),
      );
    }
    statsMap[playerId] = recentStats;
  }
  return statsMap;
});


// --- PROVIDER 3 : RECORDS PERSONNELS ---
final playerRecordsProvider = FutureProvider<Map<String, PersonalRecords>>((ref) async {
  final history = ref.watch(historyProvider);
  final players = ref.watch(playerProvider);

  final Map<String, PersonalRecords> recordsMap = {};

  for (final player in players) {
    recordsMap[player.id] = PersonalRecords.zero();
  }

  for (final game in history) {
    for (final result in game.playerResults) {
      final playerId = result.playerId;
      final currentRecord = recordsMap[playerId] ?? PersonalRecords.zero();

      int bestWin = currentRecord.bestWinInThrows;
      double bestAcc = currentRecord.bestAccuracyInGame;

      // --- CORRECTION APPLIQUÉE ---
      if (result.rank == 1) {
        if (bestWin == 0 || result.totalThrows.toInt() < bestWin) {
          bestWin = result.totalThrows.toInt();
        }
      }
      
      if (result.totalThrows.toInt() > 0) {
        final acc = (result.totalThrows.toInt() - result.totalMisses.toInt()) / result.totalThrows.toInt();
        if (acc > bestAcc) {
          bestAcc = acc;
        }
      }
      // --- FIN CORRECTION ---
      recordsMap[playerId] = PersonalRecords(
        bestWinInThrows: bestWin,
        bestAccuracyInGame: bestAcc,
        gamesPlayed: currentRecord.gamesPlayed + 1,
      );
    }
  }
  return recordsMap;
});


// --- NOUVEAU : FOURNISSEUR DE DONNÉES POUR LES GRAPHIQUES (v2) ---

/// Classe pour contenir les stats CUMULÉES à un instant T (après chaque partie).
class PlayerEvolutionDataPoint {
  final int gameIndex; // 0, 1, 2... (Axe X)
  final double cumulativePrecision; // 0.0 - 1.0
  final double cumulativeWinRate; // 0.0 - 1.0
  final double cumulativeElimRate; // 0.0 - 1.0

  PlayerEvolutionDataPoint({
    required this.gameIndex,
    required this.cumulativePrecision,
    required this.cumulativeWinRate,
    required this.cumulativeElimRate,
  });
}

/// Fournit les données de progression CUMULÉES pour un joueur.
final playerChartDataProvider = FutureProvider.family<List<PlayerEvolutionDataPoint>, String>((ref, playerId) async {
  
  final history = ref.watch(historyProvider);
  
  // On veut les parties de la plus ancienne à la plus récente
  final chronologicalHistory = List.from(history.reversed);
  
  final List<PlayerEvolutionDataPoint> dataPoints = [];
  
  // Variables cumulatives
  int cumulativeThrows = 0;
  int cumulativeMisses = 0;
  int cumulativeWins = 0;
  int cumulativeElims = 0;
  int gameIndex = 0;

  for (final game in chronologicalHistory) {
    // Trouve le résultat du joueur dans cette partie
    final result = game.playerResults.firstWhere(
      (r) => r.playerId == playerId,
      // Placeholder au cas où (ne devrait pas arriver si l'historique est propre)
      orElse: () => PlayerResult(playerId: '', playerName: '', score: 0, wasEliminated: false, totalThrows: 0, totalMisses: 0),
    );

    // Si le joueur n'a pas participé (id vide), on saute
    if (result.playerId.isEmpty) continue;

    // Met à jour les totaux
    final num throwsAsNum = result.totalThrows;
    final num missesAsNum = result.totalMisses;

    // --- CORRECTION APPORTÉE ICI (suppression des '!') ---
    cumulativeThrows = cumulativeThrows + throwsAsNum.toInt();
    cumulativeMisses = cumulativeMisses + missesAsNum.toInt();
    // --- FIN CORRECTION ---
    
    if (result.rank == 1) cumulativeWins++;
    if (result.wasEliminated) cumulativeElims++;
    
    final int totalGames = gameIndex + 1;

    // Calcule les taux cumulés
    double precision = (cumulativeThrows == 0) ? 0.0 : (cumulativeThrows - cumulativeMisses) / cumulativeThrows;
    double winRate = cumulativeWins / totalGames;
    double elimRate = cumulativeElims / totalGames;

    dataPoints.add(
      PlayerEvolutionDataPoint(
        gameIndex: gameIndex,
        cumulativePrecision: precision,
        cumulativeWinRate: winRate,
        cumulativeElimRate: elimRate,
      )
    );
    
    gameIndex++;
  }

  return dataPoints;
});