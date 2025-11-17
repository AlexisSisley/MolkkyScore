// Fichier : lib/core/providers/badges_provider.dart

// --- AJOUTÉ ICI POUR RÉSOUDRE LE CONFLIT ---
import 'package:flutter/material.dart' hide Badge;
// --- FIN AJOUT ---
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/core/providers/history_provider.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/core/providers/stats_provider.dart';
import 'package:molkky_score/models/badge.dart';
import 'package:molkky_score/models/game_result.dart'; // Import pour PlayerResult
import 'package:molkky_score/models/player_stats.dart'; // Import pour PlayerStats

/// Fournit la liste des badges débloqués pour chaque joueur.
/// Format: Map<PlayerID, Set<BadgeType>>
final badgesProvider = FutureProvider<Map<String, Set<BadgeType>>>((ref) async {
  
  // Dépendances
  final history = ref.watch(historyProvider);
  final allPlayers = ref.watch(playerProvider);
  final globalStatsMap = await ref.watch(playerStatsProvider.future);
  
  final Map<String, Set<BadgeType>> playerBadges = {};

  // Itère sur chaque joueur
  for (final player in allPlayers) {
    final playerId = player.id;
    final stats = globalStatsMap[playerId] ?? PlayerStats.zero(playerId);
    final badges = <BadgeType>{};

    // 1. Badges basés sur les stats globales (facile)
    if (stats.totalGamesPlayed >= 10) badges.add(BadgeType.TenGames);
    if (stats.totalGamesPlayed >= 50) badges.add(BadgeType.FiftyGames);
    if (stats.totalGamesPlayed >= 100) badges.add(BadgeType.HundredGames);
    
    if (stats.totalWins >= 1) badges.add(BadgeType.FirstWin);
    if (stats.totalWins >= 10) badges.add(BadgeType.TenWins);
    if (stats.totalWins >= 50) badges.add(BadgeType.FiftyWins);
    if (stats.totalWins >= 100) badges.add(BadgeType.HundredWins);

    // 2. Badges basés sur l'historique (plus complexe)
    // On utilise le helper 'playerResults' qui aplatit les équipes
    final chronologicalHistory = List.from(history.reversed);

    int winStreak = 0;
    int notEliminatedStreak = 0;

    for (final game in chronologicalHistory) {
      final result = game.playerResults.firstWhere(
        (r) => r.playerId == playerId,
        // --- CORRECTION : Ajout des champs manquants ---
        orElse: () => PlayerResult(
          playerId: '', 
          playerName: '', 
          score: 0, 
          wasEliminated: false,
          totalThrows: 0,
          totalMisses: 0,
        ),
        // --- FIN CORRECTION ---
      );

      if (result.playerId.isEmpty) continue; // Le joueur n'a pas joué cette partie
      
      // 'NoMissesGame'
      if (result.totalThrows >= 5 && result.totalMisses == 0) {
        badges.add(BadgeType.NoMissesGame);
      }
      
      // 'WinUnder10Throws'
      if (result.rank == 1 && result.totalThrows < 10) {
        badges.add(BadgeType.WinUnder10Throws);
      }
      
      // 'ThreeWinsInARow'
      if (result.rank == 1) {
        winStreak++;
      } else {
        winStreak = 0; // Reset la série
      }
      
      if (winStreak >= 3) {
        badges.add(BadgeType.ThreeWinsInARow);
      }

      // 'NotEliminated10Games'
      if (!result.wasEliminated) {
        notEliminatedStreak++;
      } else {
        notEliminatedStreak = 0; // Reset la série
      }
      
      if (notEliminatedStreak >= 10) {
        badges.add(BadgeType.NotEliminated10Games);
      }
    }
    
    playerBadges[playerId] = badges;
  }

  return playerBadges;
});