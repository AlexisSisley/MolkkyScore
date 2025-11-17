// Fichier : lib/features/history/screens/history_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:molkky_score/core/providers/history_provider.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/models/game_result.dart';
import 'package:molkky_score/features/game/screens/podium_screen.dart';
import 'package:collection/collection.dart';
import 'package:molkky_score/models/player.dart';
// --- NOUVEL IMPORT ---
import 'package:molkky_score/models/settings.dart';
// --- FIN NOUVEL IMPORT ---

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final Map<String, ExpansionTileController> _tileControllers = {};
  bool _isInitialized = false;
  bool _allExpanded = false;

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(date);
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, GameResult result) {
    // ... (méthode _showDeleteDialog inchangée)
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la partie ?'),
        content: const Text(
          'Cette action est irréversible et supprimera cette partie de l\'historique et des statistiques.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              ref.read(historyProvider.notifier).deleteGameResult(result.id);
              _tileControllers.remove(result.id);
              Navigator.of(ctx).pop();
            },
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final allPlayers = ref.watch(playerProvider);
    final theme = Theme.of(context);

    // Initialise les controllers
    for (final result in history) {
      _tileControllers.putIfAbsent(result.id, () => ExpansionTileController());
    }
    if (!_isInitialized && history.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _tileControllers[history.first.id]?.expand();
          setState(() {
            _isInitialized = true;
          });
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des parties'),
        actions: [
          // ... (bouton Tout/Rien inchangé)
          if (history.isNotEmpty)
            IconButton(
              icon: Icon(_allExpanded ? Icons.unfold_less : Icons.unfold_more),
              tooltip: _allExpanded ? 'Tout enrouler' : 'Tout dérouler',
              onPressed: () {
                setState(() {
                  _allExpanded = !_allExpanded;
                  if (_allExpanded) {
                    _tileControllers.values.forEach((controller) => controller.expand());
                  } else {
                    _tileControllers.values.forEach((controller) => controller.collapse());
                  }
                });
              },
            )
        ],
      ),
      body: history.isEmpty
          ? Center( 
              child: Text(
                'Aucune partie terminée dans l\'historique.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final result = history[index];
                final formattedDate = _formatDate(result.date);

                // --- LOGIQUE SOUS-TITRE MODIFIÉE ---
                String subtitleText;
                final winner = result.winnerTeam; // Utilise le helper d'équipe
                if (winner != null) {
                  subtitleText = '🏆 ${winner.teamName}';
                } else {
                  subtitleText = 'Aucun gagnant';
                }
                // --- FIN MODIFICATION ---

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                  child: ExpansionTile(
                    key: PageStorageKey(result.id),
                    controller: _tileControllers[result.id],
                    onExpansionChanged: (isExpanding) {
                      // ... (logique onExpansionChanged inchangée)
                      if (isExpanding && !_allExpanded) {
                        if (_tileControllers.values.every((c) => c.isExpanded)) {
                          setState(() { _allExpanded = true; });
                        }
                      } else if (!isExpanding && _allExpanded) {
                        setState(() { _allExpanded = false; });
                      }
                    },
                    shape: Border.all(color: Colors.transparent),
                    leading: CircleAvatar(
                      backgroundColor: theme.primaryColor.withAlpha(25), // Opacité 0.1
                      child: Text(
                        '${history.length - index}',
                        style: TextStyle(
                          color: theme.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      formattedDate,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      subtitleText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.emoji_events_outlined),
                          tooltip: 'Voir le podium',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (ctx) => PodiumScreen(
                                  gameResult: result,
                                  fromHistory: true, 
                                ),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_forever, color: theme.colorScheme.error),
                          tooltip: 'Supprimer cette partie',
                          onPressed: () {
                            _showDeleteDialog(context, ref, result);
                          },
                        ),
                      ],
                    ),
                    // Contenu déroulé
                    children: [
                      // --- MÉTHODE D'AFFICHAGE MODIFIÉE ---
                      _buildRankings(context, result, allPlayers),
                      // --- FIN MODIFICATION ---
                      const SizedBox(height: 8),
                    ],
                  ),
                );
              },
            ),
    );
  }

  // --- WIDGET D'AFFICHAGE MODIFIÉ ---
  Widget _buildRankings(
    BuildContext context, GameResult result, List<Player> allPlayers
  ) {
    final theme = Theme.of(context);

    // Si c'est un jeu SOLO, on affiche les joueurs
    if (result.gameMode == GameMode.solo) {
      return _buildPlayerRankings(context, result, allPlayers);
    }
    
    // Si c'est un jeu en ÉQUIPE, on affiche les équipes
    return _buildTeamRankings(context, result, allPlayers);
  }

  /// Construit la liste des joueurs (pour le mode SOLO)
  Widget _buildPlayerRankings(
      BuildContext context, GameResult result, List<Player> allPlayers) {
    final theme = Theme.of(context);
    
    // On utilise le helper 'playerResults' qui aplatit tout
    final playerResults = result.playerResults;
    // On re-trie par rang (car le helper ne garantit pas l'ordre)
    playerResults.sort((a,b) {
      if (a.rank == null && b.rank == null) {
        return b.score.compareTo(a.score);
      }
      if (a.rank == null) {
        return 1;
      }
      if (b.rank == null) {
        return -1;
      }
      return a.rank!.compareTo(b.rank!);
    });

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      color: theme.colorScheme.surface,
      child: Column(
        children: playerResults.mapIndexed((index, playerResult) {
          final livePlayer = allPlayers.firstWhereOrNull((p) => p.id == playerResult.playerId);
          final playerName = livePlayer?.name ?? playerResult.playerName;
          final bool isPodium = (playerResult.rank ?? 0) > 0 && (playerResult.rank ?? 0) <= 3;
          final bool isEliminated = playerResult.wasEliminated;

          String rankText;
          if (playerResult.rank == 1) {
            rankText = '🥇';
          } else if (playerResult.rank == 2) {
            rankText = '🥈';
          } else if (playerResult.rank == 3) {
            rankText = '🥉';
          } else if (isEliminated) {
            rankText = '❌';
          } else if (playerResult.rank != null) {
            rankText = '${playerResult.rank}.';
          } else {
            rankText = '-';
          }

          final precision = (playerResult.totalThrows - playerResult.totalMisses) / (playerResult.totalThrows > 0 ? playerResult.totalThrows : 1) * 100;
          
          final style = TextStyle(
            fontWeight: isPodium ? FontWeight.bold : FontWeight.normal,
            decoration: isEliminated ? TextDecoration.lineThrough : TextDecoration.none,
            color: isEliminated ? Colors.grey[600] : null,
            fontSize: 14,
          );
          
          final smallStyle = (theme.textTheme.bodySmall ?? const TextStyle()).copyWith(
            decoration: isEliminated ? TextDecoration.lineThrough : TextDecoration.none,
            color: isEliminated ? Colors.grey[600] : theme.textTheme.bodySmall?.color,
          );

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(
              children: [
                SizedBox(width: 32, child: Text(rankText, style: theme.textTheme.titleMedium?.copyWith(color: isPodium ? theme.primaryColor : null, fontWeight: isPodium ? FontWeight.bold : FontWeight.normal))),
                Expanded(flex: 5, child: Text(playerName, style: style, overflow: TextOverflow.ellipsis)),
                Expanded(flex: 3, child: Text('Préc: ${precision.toStringAsFixed(0)}%', textAlign: TextAlign.right, style: smallStyle)),
                Expanded(flex: 3, child: Text(isEliminated ? 'Éliminé' : '${playerResult.score} pts', textAlign: TextAlign.right, style: style)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
  
  /// Construit la liste des équipes (pour le mode ÉQUIPE)
  Widget _buildTeamRankings(
      BuildContext context, GameResult result, List<Player> allPlayers) {
    final theme = Theme.of(context);

    // On utilise 'teamResults' directement
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      color: theme.colorScheme.surface,
      child: Column(
        children: result.teamResults.mapIndexed((index, teamResult) {
          final bool isPodium = (teamResult.teamRank ?? 0) > 0 && (teamResult.teamRank ?? 0) <= 3;

          String rankText;
          if (teamResult.teamRank == 1) {
            rankText = '🥇';
          } else if (teamResult.teamRank == 2) {
            rankText = '🥈';
          } else if (teamResult.teamRank == 3) {
            rankText = '🥉';
          } else if (teamResult.teamRank != null) {
            rankText = '${teamResult.teamRank}.';
          } else {
            rankText = '-';
          }

          final style = TextStyle(
            fontWeight: isPodium ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          );
          
          final playerNames = teamResult.playerResults.map((p) => p.playerName).join(', ');

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(
              children: [
                SizedBox(width: 32, child: Text(rankText, style: theme.textTheme.titleMedium?.copyWith(color: isPodium ? theme.primaryColor : null, fontWeight: isPodium ? FontWeight.bold : FontWeight.normal))),
                Expanded(
                  flex: 5, 
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teamResult.teamName, style: style, overflow: TextOverflow.ellipsis),
                      Text(playerNames, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
                    ],
                  )
                ),
                Expanded(flex: 3, child: Text('${teamResult.teamScore} pts', textAlign: TextAlign.right, style: style)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
  // --- FIN MODIFICATION ---
}