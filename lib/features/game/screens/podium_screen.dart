// Fichier : lib/features/game/screens/podium_screen.dart

import 'dart:io';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:molkky_score/models/game_result.dart';
import 'package:molkky_score/models/player.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'package:molkky_score/core/providers/game_provider.dart';
import 'package:molkky_score/features/home/screens/home_screen.dart';
// --- NOUVEL IMPORT ---
import 'package:molkky_score/models/settings.dart';
// --- FIN NOUVEL IMPORT ---

class PodiumScreen extends ConsumerWidget {
  const PodiumScreen({
    super.key,
    required this.gameResult,
    this.fromHistory = false, 
  });

  final GameResult gameResult;
  final bool fromHistory; 

  Player? _getPlayerById(WidgetRef ref, String id) {
    final allPlayers = ref.read(playerProvider);
    return allPlayers.firstWhereOrNull((p) => p.id == id);
  }
  
  // --- MÉTHODE DE PARTAGE MISE À JOUR ---
  void _shareResults(BuildContext context, WidgetRef ref) {
    String shareText = "Résultats de la partie de Mölkky:\n";
    shareText += "Partie du ${DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(gameResult.date)}\n";
    
    if (gameResult.gameMode == GameMode.solo) {
      shareText += "Mode: Solo\n\n";
    } else {
      shareText += "Mode: Équipes\n\n";
    }
    
    // Itère sur les TeamResult (triés par rang)
    for (var (index, teamResult) in gameResult.teamResults.mapIndexed((index, result) => (index, result))) {
      
      String rank = "${index + 1}.";
      if (teamResult.teamRank == 1) rank = "🥇";
      if (teamResult.teamRank == 2) rank = "🥈";
      if (teamResult.teamRank == 3) rank = "🥉";
      
      String scoreInfo = "${teamResult.teamScore} pts";
      
      // En mode équipe, montre les membres
      if (gameResult.gameMode == GameMode.team) {
        final playerNames = teamResult.playerResults.map((p) {
          return _getPlayerById(ref, p.playerId)?.name ?? p.playerName;
        }).join(', ');
        shareText += "$rank ${teamResult.teamName} ($playerNames) - $scoreInfo\n";
      } else {
        // En mode solo, le nom de l'équipe est le nom du joueur
        shareText += "$rank ${teamResult.teamName} - $scoreInfo\n";
      }
    }
    
    Share.share(shareText, subject: 'Résultats Mölkky');
  }
  // --- FIN MÉTHODE DE PARTAGE ---


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final formattedDate = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(gameResult.date);

    // --- LOGIQUE PODIUM MISE À JOUR ---
    // Lit les TeamResult
    final teams = gameResult.teamResults;
    final team1 = teams.firstWhereOrNull((t) => t.teamRank == 1);
    final team2 = teams.firstWhereOrNull((t) => t.teamRank == 2);
    final team3 = teams.firstWhereOrNull((t) => t.teamRank == 3);
    // --- FIN LOGIQUE PODIUM ---

    return Scaffold(
      appBar: AppBar(
        // ... (appbar inchangée)
        automaticallyImplyLeading: false,
        title: const Text(''), 
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareResults(context, ref),
            tooltip: 'Partager les résultats',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0).copyWith(
              bottom: 100, 
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Résultats', style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(formattedDate, style: theme.textTheme.titleMedium?.copyWith(color: theme.textTheme.bodySmall?.color)),
                const SizedBox(height: 24),
                
                // --- PODIUM MODIFIÉ ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (team2 != null)
                      _PodiumSlot(
                        teamResult: team2,
                        player: _getPlayerById(ref, team2.playerResults.first.playerId), // Prend le 1er joueur pour l'image
                        gameMode: gameResult.gameMode,
                        rank: 2,
                        color: Colors.grey.shade400,
                        height: 100,
                        isWinner: false,
                      ),
                    if (team1 != null)
                      _PodiumSlot(
                        teamResult: team1,
                        player: _getPlayerById(ref, team1.playerResults.first.playerId),
                        gameMode: gameResult.gameMode,
                        rank: 1,
                        color: theme.primaryColor,
                        height: 130,
                        isWinner: true,
                      ),
                    if (team3 != null)
                      _PodiumSlot(
                        teamResult: team3,
                        player: _getPlayerById(ref, team3.playerResults.first.playerId),
                        gameMode: gameResult.gameMode,
                        rank: 3,
                        color: const Color(0xFFCD7F32), // Bronze
                        height: 80,
                        isWinner: false,
                      ),
                  ],
                ),
                // --- FIN PODIUM MODIFIÉ ---
                
                const SizedBox(height: 32),
                Text('Tableau des scores', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                
                // --- TABLEAU DES SCORES MODIFIÉ ---
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: DataTable(
                    headingRowColor: MaterialStateProperty.all(theme.colorScheme.surface),
                    columns: (gameResult.gameMode == GameMode.team)
                      ? const [ // Colonnes Équipe
                        DataColumn(label: Text('Rang')),
                        DataColumn(label: Text('Équipe')),
                        DataColumn(label: Text('Joueurs')),
                        DataColumn(label: Text('Score'), numeric: true),
                      ]
                      : const [ // Colonnes Solo
                        DataColumn(label: Text('Rang')),
                        DataColumn(label: Text('Joueur')),
                        DataColumn(label: Text('Précision'), numeric: true),
                        DataColumn(label: Text('Score'), numeric: true),
                      ],
                    
                    rows: gameResult.teamResults.mapIndexed((index, teamResult) {
                      
                      // Logique pour le mode SOLO
                      if (gameResult.gameMode == GameMode.solo) {
                        final playerResult = teamResult.playerResults.first;
                        final livePlayer = _getPlayerById(ref, playerResult.playerId);
                        final playerName = livePlayer?.name ?? playerResult.playerName;

                        final double precision = (playerResult.totalThrows > 0)
                            ? (playerResult.totalThrows - playerResult.totalMisses) / playerResult.totalThrows
                            : 0.0;
                        final String precisionText = '${(precision * 100).toStringAsFixed(0)}%';
                        
                        final textStyle = TextStyle(
                          decoration: playerResult.wasEliminated ? TextDecoration.lineThrough : TextDecoration.none,
                        );

                        return DataRow(
                          cells: [
                            DataCell(Text(
                              playerResult.wasEliminated ? 'E' : '${index + 1}',
                              style: TextStyle(fontWeight: playerResult.rank != null ? FontWeight.bold : FontWeight.normal),
                            )),
                            DataCell(Text(playerName, style: textStyle)),
                            DataCell(Text(playerResult.wasEliminated ? '-' : precisionText, style: textStyle)),
                            DataCell(Text('${playerResult.score}', style: textStyle)),
                          ],
                        );
                      }
                      
                      // Logique pour le mode ÉQUIPE
                      else {
                        final playerNames = teamResult.playerResults.map((p) {
                          return _getPlayerById(ref, p.playerId)?.name ?? p.playerName;
                        }).join(', ');
                        
                        return DataRow(
                          cells: [
                            DataCell(Text(
                              '${index + 1}',
                              style: TextStyle(fontWeight: teamResult.teamRank != null ? FontWeight.bold : FontWeight.normal),
                            )),
                            DataCell(Text(teamResult.teamName)),
                            DataCell(Text(playerNames, style: const TextStyle(fontSize: 12))),
                            DataCell(Text('${teamResult.teamScore}')),
                          ],
                        );
                      }

                    }).toList(),
                  ),
                ),
                // --- FIN TABLEAU MODIFIÉ ---
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        // ... (bottom bar inchangée)
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: () {
              if (fromHistory) {
                Navigator.of(context).pop();
              } else {
                ref.read(activeGameProvider.notifier).endGame();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (ctx) => const HomeScreen()),
                  (route) => false, 
                );
              }
            },
            child: Text(
              fromHistory ? 'Fermer' : 'Fermer et retourner à l\'accueil'
            ),
          ),
        ),
      ),
    );
  }
}

// --- WIDGET _PodiumSlot MODIFIÉ ---
// Il prend maintenant un TeamResult
class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.teamResult,
    required this.player, // Premier joueur (pour l'image)
    required this.gameMode,
    required this.rank,
    required this.color,
    required this.height,
    this.isWinner = false,
  });

  final TeamResult teamResult;
  final Player? player; // Le premier joueur de l'équipe (pour l'avatar)
  final GameMode gameMode;
  final int rank;
  final Color color;
  final double height;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Le nom affiché est le nom de l'équipe
    final displayName = teamResult.teamName;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              if (isWinner)
                Container(
                  width: 70, 
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.amber, 
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withOpacity(0.6),
                        blurRadius: 10,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                ),
              CircleAvatar(
                radius: 30,
                backgroundImage: player?.imagePath != null
                    ? FileImage(File(player!.imagePath!))
                    : null,
                // En mode équipe, affiche une icône de groupe si pas d'image
                child: (player?.imagePath == null)
                    ? (gameMode == GameMode.team 
                        ? Icon(Icons.group, size: 30, color: theme.colorScheme.onSurface) 
                        : Text(player?.initial ?? '?', style: theme.textTheme.headlineMedium))
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            displayName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Container(
            width: 80,
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Center(
              child: Text(
                '$rank',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}